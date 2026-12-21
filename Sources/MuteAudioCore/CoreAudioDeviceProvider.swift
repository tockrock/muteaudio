import CoreAudio

/// The real device layer.
public struct CoreAudioDeviceProvider: AudioDeviceProviding {
    private let log: (String) -> Void

    /// - Parameter log: receives `--verbose` messages.
    public init(log: @escaping (String) -> Void = { _ in }) {
        self.log = log
    }

    public func outputDevices() throws -> [AudioDevice] {
        let system = AudioObjectID(kAudioObjectSystemObject)
        let ids = try objectIDs(system, address(kAudioHardwarePropertyDevices))
        let defaultID = try uint32(system, address(kAudioHardwarePropertyDefaultOutputDevice))

        var devices: [AudioDevice] = []
        for id in ids where outputStreamCount(id) > 0 {
            guard let uid = try? string(id, address(kAudioDevicePropertyDeviceUID)) else {
                log("skipping device \(id): no UID")
                continue
            }
            let name = (try? string(id, address(kAudioObjectPropertyName))) ?? uid
            let transportCode = (try? uint32(id, address(kAudioDevicePropertyTransportType))) ?? 0
            devices.append(AudioDevice(
                id: id,
                uid: uid,
                name: name,
                transport: transportType(transportCode),
                source: dataSource(id),
                muted: muteState(id),
                isDefault: id == defaultID
            ))
        }
        return devices
    }

    public func setMute(_ muted: Bool, on device: AudioDevice) throws {
        let id = device.id
        let channels = outputChannelCount(id)
        let mainSettable = isSettable(id, muteAddress(kAudioObjectPropertyElementMain))
        let channelSettable = channels > 0
            ? (1...channels).map { isSettable(id, muteAddress(UInt32($0))) }
            : []
        log("mute settable: main \(mainSettable), channels \(channelSettable)")

        guard let elements = MuteElements.select(mainSettable: mainSettable, channelSettable: channelSettable) else {
            throw MuteAudioError.muteNotSupported("\(device.name) has no settable mute")
        }
        if elements != [kAudioObjectPropertyElementMain] {
            log("main element not settable; setting channels \(elements)")
        }

        for element in elements {
            var address = muteAddress(element)
            var value: UInt32 = muted ? 1 : 0
            let status = AudioObjectSetPropertyData(id, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &value)
            guard status == noErr else {
                throw MuteAudioError.coreAudio("could not set mute on \(device.name), element \(element)", status)
            }
        }
    }

    // MARK: - Device properties

    private func outputStreamCount(_ id: AudioObjectID) -> Int {
        var address = address(kAudioDevicePropertyStreams, kAudioObjectPropertyScopeOutput)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr else { return 0 }
        return Int(size) / MemoryLayout<AudioStreamID>.size
    }

    private func outputChannelCount(_ id: AudioObjectID) -> Int {
        var address = address(kAudioDevicePropertyStreamConfiguration, kAudioObjectPropertyScopeOutput)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr, size > 0 else { return 0 }
        let raw = UnsafeMutableRawPointer.allocate(
            byteCount: Int(size),
            alignment: MemoryLayout<AudioBufferList>.alignment
        )
        defer { raw.deallocate() }
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, raw) == noErr else { return 0 }
        let buffers = UnsafeMutableAudioBufferListPointer(raw.assumingMemoryBound(to: AudioBufferList.self))
        return buffers.reduce(0) { $0 + Int($1.mNumberChannels) }
    }

    private func dataSource(_ id: AudioObjectID) -> DataSource? {
        let address = address(kAudioDevicePropertyDataSource, kAudioObjectPropertyScopeOutput)
        guard hasProperty(id, address), let code = try? uint32(id, address) else { return nil }
        return DataSource(code: code)
    }

    /// Main element if it has mute; otherwise all channels with mute, muted only if all are.
    private func muteState(_ id: AudioObjectID) -> Bool? {
        let main = muteAddress(kAudioObjectPropertyElementMain)
        if hasProperty(id, main) {
            return (try? uint32(id, main)).map { $0 != 0 }
        }
        let channels = outputChannelCount(id)
        guard channels > 0 else { return nil }
        let values = (1...channels)
            .map { muteAddress(UInt32($0)) }
            .filter { hasProperty(id, $0) }
            .compactMap { try? uint32(id, $0) }
        return values.isEmpty ? nil : values.allSatisfy { $0 != 0 }
    }

    private func transportType(_ code: UInt32) -> TransportType {
        switch code {
        case kAudioDeviceTransportTypeBuiltIn: .builtin
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE: .bluetooth
        case kAudioDeviceTransportTypeUSB: .usb
        case kAudioDeviceTransportTypeHDMI: .hdmi
        case kAudioDeviceTransportTypeDisplayPort: .displayport
        case kAudioDeviceTransportTypeThunderbolt: .thunderbolt
        case kAudioDeviceTransportTypeAirPlay: .airplay
        case kAudioDeviceTransportTypeVirtual: .virtual
        case kAudioDeviceTransportTypeAggregate, kAudioDeviceTransportTypeAutoAggregate: .aggregate
        default: .other
        }
    }

    // MARK: - CoreAudio helpers

    private func address(
        _ selector: AudioObjectPropertySelector,
        _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal,
        _ element: AudioObjectPropertyElement = kAudioObjectPropertyElementMain
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: element)
    }

    private func muteAddress(_ element: AudioObjectPropertyElement) -> AudioObjectPropertyAddress {
        address(kAudioDevicePropertyMute, kAudioObjectPropertyScopeOutput, element)
    }

    private func hasProperty(_ id: AudioObjectID, _ address: AudioObjectPropertyAddress) -> Bool {
        var address = address
        return AudioObjectHasProperty(id, &address)
    }

    private func isSettable(_ id: AudioObjectID, _ address: AudioObjectPropertyAddress) -> Bool {
        guard hasProperty(id, address) else { return false }
        var address = address
        var settable: DarwinBoolean = false
        guard AudioObjectIsPropertySettable(id, &address, &settable) == noErr else { return false }
        return settable.boolValue
    }

    private func uint32(_ id: AudioObjectID, _ address: AudioObjectPropertyAddress) throws -> UInt32 {
        var address = address
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value)
        guard status == noErr else {
            throw MuteAudioError.coreAudio("could not read property \(fourCharacterString(address.mSelector)) of object \(id)", status)
        }
        return value
    }

    private func string(_ id: AudioObjectID, _ address: AudioObjectPropertyAddress) throws -> String {
        var address = address
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = withUnsafeMutablePointer(to: &value) {
            AudioObjectGetPropertyData(id, &address, 0, nil, &size, $0)
        }
        guard status == noErr, let value else {
            throw MuteAudioError.coreAudio("could not read property \(fourCharacterString(address.mSelector)) of object \(id)", status)
        }
        return value.takeRetainedValue() as String
    }

    private func objectIDs(_ id: AudioObjectID, _ address: AudioObjectPropertyAddress) throws -> [AudioObjectID] {
        var address = address
        var size: UInt32 = 0
        var status = AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size)
        guard status == noErr else {
            throw MuteAudioError.coreAudio("could not list audio devices", status)
        }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        status = AudioObjectGetPropertyData(id, &address, 0, nil, &size, &ids)
        guard status == noErr else {
            throw MuteAudioError.coreAudio("could not list audio devices", status)
        }
        return Array(ids.prefix(Int(size) / MemoryLayout<AudioObjectID>.size))
    }
}

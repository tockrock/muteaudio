@testable import MuteAudioCore

/// A fake device layer. Devices and names here are generic fixtures, not real hardware.
final class FakeDeviceProvider: AudioDeviceProviding {
    var devices: [AudioDevice]
    var unsupportedIDs: Set<UInt32> = []
    private(set) var setMuteCalls: [(muted: Bool, id: UInt32)] = []

    init(devices: [AudioDevice]) {
        self.devices = devices
    }

    func outputDevices() throws -> [AudioDevice] {
        devices
    }

    func setMute(_ muted: Bool, on device: AudioDevice) throws {
        if unsupportedIDs.contains(device.id) {
            throw MuteAudioError.muteNotSupported("\(device.name) has no settable mute")
        }
        setMuteCalls.append((muted, device.id))
        if let index = devices.firstIndex(where: { $0.id == device.id }) {
            devices[index].muted = muted
        }
    }
}

enum Fixtures {
    static let builtin = AudioDevice(
        id: 1, uid: "BuiltInOutput", name: "Built-in Output",
        transport: .builtin, source: .speaker, muted: false
    )
    static let bluetooth = AudioDevice(
        id: 2, uid: "aa-bb-cc:output", name: "Wireless Earbuds",
        transport: .bluetooth, muted: false, isDefault: true
    )
    static let usb = AudioDevice(
        id: 3, uid: "usb-dac-1", name: "USB DAC",
        transport: .usb, muted: nil
    )

    /// The headphone jack as its own built-in device, as some Macs list it while headphones are plugged in.
    static let headphoneJack = AudioDevice(
        id: 4, uid: "BuiltInHeadphones", name: "Built-in Headphones",
        transport: .builtin, source: .headphones, muted: false, isDefault: true
    )

    /// Built-in plus wireless earbuds as the default output.
    static var earbudsDefault: [AudioDevice] { [builtin, bluetooth, usb] }

    /// Headphones plugged in: the headphone device is listed before the speaker and is the default.
    static var headphonesPluggedIn: [AudioDevice] { [headphoneJack, builtin] }
}

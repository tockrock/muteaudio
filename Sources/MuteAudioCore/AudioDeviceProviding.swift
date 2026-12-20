/// The device layer. The real implementation talks to CoreAudio; tests use a fake.
public protocol AudioDeviceProviding {
    /// All devices with at least one output stream, with `isDefault` set on the default output.
    func outputDevices() throws -> [AudioDevice]

    /// Sets mute on the device. Throws `MuteAudioError.muteNotSupported` if it has no settable mute.
    func setMute(_ muted: Bool, on device: AudioDevice) throws
}

/// Chooses which mute elements to set.
public enum MuteElements {
    /// The main element if it is settable. Otherwise every output channel, but only if all of
    /// them are settable: a partial mute is treated as unsupported. Nil means mute is unsupported.
    ///
    /// - Parameter channelSettable: whether channel `i + 1` has a settable mute.
    public static func select(mainSettable: Bool, channelSettable: [Bool]) -> [UInt32]? {
        if mainSettable { return [0] }
        guard !channelSettable.isEmpty, channelSettable.allSatisfy({ $0 }) else { return nil }
        return (1...channelSettable.count).map { UInt32($0) }
    }
}

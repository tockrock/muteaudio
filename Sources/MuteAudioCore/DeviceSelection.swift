import Foundation

public enum DeviceSelection {
    /// Finds the target device among the output devices.
    ///
    /// `.builtin` is the built-in speaker: the built-in device whose data source is the speaker.
    /// Some Macs list the headphone jack as a separate built-in device while headphones are
    /// plugged in, so list order is not used. If no built-in device reports the speaker source,
    /// the first built-in device is used.
    ///
    /// `.device` matches an exact UID first, then a name (case-insensitive). A name shared by
    /// several devices is a usage error; no match is `noMatchingDevice`.
    public static func resolve(_ target: Target, in devices: [AudioDevice]) throws -> AudioDevice {
        switch target {
        case .defaultOutput:
            guard let device = devices.first(where: \.isDefault) else {
                throw MuteAudioError.noMatchingDevice("no default output device")
            }
            return device

        case .builtin:
            let builtins = devices.filter { $0.transport == .builtin }
            guard let device = builtins.first(where: { $0.source == .speaker }) ?? builtins.first else {
                throw MuteAudioError.noMatchingDevice("no built-in output device")
            }
            return device

        case .device(let query):
            if let device = devices.first(where: { $0.uid == query }) {
                return device
            }
            let byName = devices.filter { $0.name.caseInsensitiveCompare(query) == .orderedSame }
            switch byName.count {
            case 0:
                throw MuteAudioError.noMatchingDevice("no output device with name or UID \"\(query)\"")
            case 1:
                return byName[0]
            default:
                let uids = byName.map(\.uid).joined(separator: ", ")
                throw MuteAudioError.usage("\"\(query)\" matches \(byName.count) devices; use a UID instead: \(uids)")
            }
        }
    }
}

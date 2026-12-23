import Foundation

public enum DeviceSelection {
    /// Finds the target device among the output devices.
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
            guard let device = devices.first(where: { $0.transport == .builtin }) else {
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

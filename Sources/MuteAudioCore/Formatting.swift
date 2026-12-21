import Foundation

/// Text and JSON output. Results only; messages go to stderr elsewhere.
public enum Formatting {
    public static func statusText(_ device: AudioDevice) -> String {
        """
        device:    \(device.name)
        uid:       \(device.uid)
        transport: \(device.transport.rawValue)
        source:    \(device.source?.label ?? "-")
        muted:     \(mutedLabel(device.muted))
        """
    }

    /// One line per device; the default output is marked with `*`.
    public static func listText(_ devices: [AudioDevice]) -> String {
        devices.map { device in
            let mark = device.isDefault ? "*" : " "
            return "\(mark) \(device.name)  [\(device.transport.rawValue)]  uid: \(device.uid)  muted: \(mutedLabel(device.muted))"
        }
        .joined(separator: "\n")
    }

    public static func statusJSON(_ device: AudioDevice) -> String {
        json(statusObject(device))
    }

    /// An array of status objects, each with `isDefault` added.
    public static func listJSON(_ devices: [AudioDevice]) -> String {
        json(devices.map { device -> [String: Any] in
            var object = statusObject(device)
            object["isDefault"] = device.isDefault
            return object
        })
    }

    /// The result of `--mute`/`--unmute` with `--json`. `performed` is false when a condition was not met.
    public static func actionJSON(_ action: Action, performed: Bool, device: AudioDevice) -> String {
        json([
            "action": action == .mute ? "mute" : "unmute",
            "performed": performed,
            "device": statusObject(device),
        ] as [String: Any])
    }

    private static func statusObject(_ device: AudioDevice) -> [String: Any] {
        [
            "device": device.name,
            "uid": device.uid,
            "transport": device.transport.rawValue,
            "source": device.source?.label ?? NSNull(),
            "muted": device.muted ?? NSNull(),
        ] as [String: Any]
    }

    private static func mutedLabel(_ muted: Bool?) -> String {
        muted.map { String($0) } ?? "unknown"
    }

    private static func json(_ object: Any) -> String {
        // The objects above only hold strings, booleans, NSNull, arrays and dictionaries.
        let data = try! JSONSerialization.data(
            withJSONObject: object,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        )
        return String(decoding: data, as: UTF8.self)
    }
}

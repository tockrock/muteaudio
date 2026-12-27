public enum Action: Equatable, Sendable {
    case mute, unmute, status, list
}

public enum Target: Equatable, Sendable {
    case defaultOutput
    /// The built-in speaker.
    case builtin
    /// A device by UID or name.
    case device(String)
}

/// The flags as given on the command line, before validation.
public struct Flags: Sendable {
    public var mute = false
    public var unmute = false
    public var status = false
    public var list = false
    public var builtin = false
    public var device: String?
    public var json = false
    public var verbose = false

    public init() {}
}

/// A validated command.
public struct Invocation: Equatable, Sendable {
    public var action: Action
    public var target: Target
    public var json: Bool
    public var verbose: Bool

    public init(
        action: Action = .mute,
        target: Target = .defaultOutput,
        json: Bool = false,
        verbose: Bool = false
    ) {
        self.action = action
        self.target = target
        self.json = json
        self.verbose = verbose
    }

    /// Validates flag combinations. Every conflict is a usage error (exit 2).
    public init(flags: Flags) throws {
        let actions: [(Bool, String, Action)] = [
            (flags.mute, "--mute", .mute),
            (flags.unmute, "--unmute", .unmute),
            (flags.status, "--status", .status),
            (flags.list, "--list", .list),
        ]
        let chosen = actions.filter { $0.0 }
        if chosen.count > 1 {
            throw MuteAudioError.usage("\(chosen.map(\.1).joined(separator: ", ")) cannot be used together")
        }
        let action = chosen.first?.2 ?? .mute

        if let device = flags.device, device.isEmpty {
            throw MuteAudioError.usage("--device needs a device name or UID")
        }
        if flags.builtin && flags.device != nil {
            throw MuteAudioError.usage("--builtin and --device cannot be used together")
        }
        if action == .list && (flags.builtin || flags.device != nil) {
            throw MuteAudioError.usage("--list does not take a target")
        }

        let target: Target
        if flags.builtin {
            target = .builtin
        } else if let device = flags.device {
            target = .device(device)
        } else {
            target = .defaultOutput
        }

        self.init(action: action, target: target, json: flags.json, verbose: flags.verbose)
    }
}

/// Errors, each mapped to a documented exit code.
public enum MuteAudioError: Error, Equatable {
    /// Exit 2.
    case usage(String)
    /// Exit 3.
    case noMatchingDevice(String)
    /// Exit 4.
    case muteNotSupported(String)
    /// Exit 5. Only thrown with `--strict`.
    case conditionNotMet(String)
    /// Exit 1. A CoreAudio call failed with the given status.
    case coreAudio(String, Int32)

    public var exitCode: Int32 {
        switch self {
        case .coreAudio: 1
        case .usage: 2
        case .noMatchingDevice: 3
        case .muteNotSupported: 4
        case .conditionNotMet: 5
        }
    }

    public var message: String {
        switch self {
        case .usage(let text), .noMatchingDevice(let text),
             .muteNotSupported(let text), .conditionNotMet(let text):
            text
        case .coreAudio(let text, let status):
            "\(text) (OSStatus \(status))"
        }
    }
}

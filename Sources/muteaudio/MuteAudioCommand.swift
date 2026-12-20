import ArgumentParser
import MuteAudioCore

/// Flag parsing only. Validation of combinations lives in `Invocation(flags:)`.
struct MuteAudioCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "muteaudio",
        abstract: "Mute or unmute a macOS audio output device without changing the default output.",
        discussion: """
        With no action the default is --mute. With no target the default output device is used.
        --if-speaker and --if-headphones imply --builtin.

        Exit codes: 0 success (or condition not met without --strict), 1 unexpected error,
        2 usage error, 3 no matching device, 4 device does not support mute,
        5 condition not met with --strict.
        """,
        version: MuteAudioVersion.current
    )

    @Flag(help: "Mute the target device (default action).")
    var mute = false

    @Flag(help: "Unmute the target device.")
    var unmute = false

    @Flag(help: "Print the target device's mute state.")
    var status = false

    @Flag(help: "List output devices. The default output is marked with *.")
    var list = false

    @Flag(help: "Target the built-in output device.")
    var builtin = false

    @Option(help: ArgumentHelp("Target a device by UID (preferred) or name.", valueName: "name|uid"))
    var device: String?

    @Flag(name: .customLong("if-speaker"), help: "Act only if the built-in output's active source is the speaker.")
    var ifSpeaker = false

    @Flag(name: .customLong("if-headphones"), help: "Act only if the built-in output's active source is headphones.")
    var ifHeadphones = false

    @Flag(help: "Exit with code 5 when a condition is not met.")
    var strict = false

    @Flag(help: "Print results as JSON.")
    var json = false

    @Flag(help: "Print details to stderr.")
    var verbose = false

    var flags: Flags {
        var flags = Flags()
        flags.mute = mute
        flags.unmute = unmute
        flags.status = status
        flags.list = list
        flags.builtin = builtin
        flags.device = device
        flags.ifSpeaker = ifSpeaker
        flags.ifHeadphones = ifHeadphones
        flags.strict = strict
        flags.json = json
        flags.verbose = verbose
        return flags
    }
}

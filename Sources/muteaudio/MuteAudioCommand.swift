import ArgumentParser
import MuteAudioCore

/// Flag parsing only. Validation of combinations lives in `Invocation(flags:)`.
struct MuteAudioCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "muteaudio",
        abstract: "Mute or unmute a macOS audio output device without changing the default output.",
        discussion: """
        With no action the default is --mute. With no target the default output device is used.

        Exit codes: 0 success, 1 unexpected error, 2 usage error, 3 no matching device,
        4 device does not support mute.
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

    @Flag(help: "Target the built-in speaker, even when headphones or another device is the default output.")
    var builtin = false

    @Option(help: ArgumentHelp("Target a device by UID (preferred) or name.", valueName: "name|uid"))
    var device: String?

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
        flags.json = json
        flags.verbose = verbose
        return flags
    }
}

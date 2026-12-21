import Foundation
import MuteAudioCore

func printError(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

let command: MuteAudioCommand
do {
    command = try MuteAudioCommand.parse()
} catch {
    // --help and --version arrive here as clean exits.
    if MuteAudioCommand.exitCode(for: error) == .success {
        MuteAudioCommand.exit(withError: error)
    }
    printError(MuteAudioCommand.fullMessage(for: error))
    exit(2)
}

do {
    let invocation = try Invocation(flags: command.flags)
    let log: (String) -> Void = invocation.verbose ? { printError("muteaudio: \($0)") } : { _ in }
    let runner = Runner(provider: CoreAudioDeviceProvider(log: log), log: log)
    if let output = try runner.run(invocation) {
        print(output)
    }
    exit(0)
} catch let error as MuteAudioError {
    printError("muteaudio: \(error.message)")
    if case .usage = error {
        printError("See 'muteaudio --help'.")
    }
    exit(error.exitCode)
} catch {
    printError("muteaudio: \(error)")
    exit(1)
}

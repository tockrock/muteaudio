import Testing
@testable import MuteAudioCore

@Suite struct InvocationTests {
    private func invocation(_ configure: (inout Flags) -> Void) throws -> Invocation {
        var flags = Flags()
        configure(&flags)
        return try Invocation(flags: flags)
    }

    private func expectUsageError(_ configure: (inout Flags) -> Void) {
        #expect {
            _ = try invocation(configure)
        } throws: { error in
            guard case .usage = error as? MuteAudioError else { return false }
            return true
        }
    }

    @Test func defaultsToMuteOnDefaultOutput() throws {
        #expect(try invocation { _ in } == Invocation(action: .mute, target: .defaultOutput))
    }

    @Test func picksActionAndTarget() throws {
        #expect(try invocation { $0.unmute = true; $0.builtin = true } == Invocation(action: .unmute, target: .builtin))
        #expect(try invocation { $0.status = true; $0.device = "x" } == Invocation(action: .status, target: .device("x")))
        #expect(try invocation { $0.list = true; $0.json = true } == Invocation(action: .list, json: true))
    }

    @Test func rejectsConflictingActions() {
        expectUsageError { $0.mute = true; $0.unmute = true }
        expectUsageError { $0.status = true; $0.mute = true }
        expectUsageError { $0.list = true; $0.unmute = true }
        expectUsageError { $0.status = true; $0.list = true }
    }

    @Test func rejectsConflictingTargets() {
        expectUsageError { $0.builtin = true; $0.device = "x" }
        expectUsageError { $0.list = true; $0.builtin = true }
        expectUsageError { $0.list = true; $0.device = "x" }
        expectUsageError { $0.device = "" }
    }
}

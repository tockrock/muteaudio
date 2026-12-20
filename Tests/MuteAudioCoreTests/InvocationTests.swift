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

    @Test func conditionImpliesBuiltin() throws {
        let result = try invocation { $0.unmute = true; $0.ifSpeaker = true; $0.strict = true }
        #expect(result == Invocation(action: .unmute, target: .builtin, condition: .speaker, strict: true))
        #expect(try invocation { $0.ifHeadphones = true }.condition == .headphones)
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

    @Test func rejectsMisusedConditions() {
        expectUsageError { $0.ifSpeaker = true; $0.ifHeadphones = true }
        expectUsageError { $0.ifSpeaker = true; $0.device = "x" }
        expectUsageError { $0.ifSpeaker = true; $0.status = true }
        expectUsageError { $0.ifHeadphones = true; $0.list = true }
    }

    @Test func conditionEvaluation() {
        #expect(Condition.speaker.isMet(by: .speaker))
        #expect(!Condition.speaker.isMet(by: .headphones))
        #expect(Condition.headphones.isMet(by: .headphones))
        #expect(!Condition.speaker.isMet(by: nil))
        #expect(!Condition.headphones.isMet(by: .other("line")))
    }
}

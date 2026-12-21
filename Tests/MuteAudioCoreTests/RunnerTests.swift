import Testing
@testable import MuteAudioCore

@Suite struct RunnerTests {
    @Test func mutesDefaultOutput() throws {
        let fake = FakeDeviceProvider(devices: Fixtures.earbudsDefault)
        let output = try Runner(provider: fake).run(Invocation())
        #expect(output == nil)
        #expect(fake.setMuteCalls.map(\.id) == [Fixtures.bluetooth.id])
        #expect(fake.setMuteCalls.map(\.muted) == [true])
    }

    @Test func mutesBuiltinWhileEarbudsAreDefault() throws {
        let fake = FakeDeviceProvider(devices: Fixtures.earbudsDefault)
        _ = try Runner(provider: fake).run(Invocation(target: .builtin))
        #expect(fake.setMuteCalls.map(\.id) == [Fixtures.builtin.id])
        #expect(fake.devices.first { $0.isDefault } == Fixtures.bluetooth)
    }

    @Test func actsWhenConditionIsMet() throws {
        let fake = FakeDeviceProvider(devices: Fixtures.earbudsDefault)
        _ = try Runner(provider: fake).run(Invocation(action: .unmute, target: .builtin, condition: .speaker))
        #expect(fake.setMuteCalls.map(\.muted) == [false])
    }

    @Test func unmetConditionDoesNothingAndSucceeds() throws {
        let fake = FakeDeviceProvider(devices: Fixtures.earbudsDefault)
        var messages: [String] = []
        let output = try Runner(provider: fake, log: { messages.append($0) })
            .run(Invocation(target: .builtin, condition: .headphones))
        #expect(output == nil)
        #expect(fake.setMuteCalls.isEmpty)
        #expect(messages.contains { $0.contains("condition not met") })
    }

    @Test func unmetConditionWithStrictExitsFive() {
        let fake = FakeDeviceProvider(devices: Fixtures.earbudsDefault)
        #expect {
            try Runner(provider: fake).run(Invocation(target: .builtin, condition: .headphones, strict: true))
        } throws: { ($0 as? MuteAudioError)?.exitCode == 5 }
        #expect(fake.setMuteCalls.isEmpty)
    }

    @Test func unknownSourceDoesNotMeetCondition() throws {
        var builtin = Fixtures.builtin
        builtin.source = nil
        let fake = FakeDeviceProvider(devices: [builtin])
        _ = try Runner(provider: fake).run(Invocation(target: .builtin, condition: .speaker))
        #expect(fake.setMuteCalls.isEmpty)
    }

    @Test func unsupportedMuteExitsFour() {
        let fake = FakeDeviceProvider(devices: Fixtures.earbudsDefault)
        fake.unsupportedIDs = [Fixtures.usb.id]
        #expect {
            try Runner(provider: fake).run(Invocation(target: .device("usb-dac-1")))
        } throws: { ($0 as? MuteAudioError)?.exitCode == 4 }
    }

    @Test func statusDoesNotChangeAnything() throws {
        let fake = FakeDeviceProvider(devices: Fixtures.earbudsDefault)
        let output = try Runner(provider: fake).run(Invocation(action: .status, target: .builtin))
        #expect(output == Formatting.statusText(Fixtures.builtin))
        #expect(fake.setMuteCalls.isEmpty)
    }

    @Test func listPrintsNothingWithoutDevices() throws {
        let fake = FakeDeviceProvider(devices: [])
        #expect(try Runner(provider: fake).run(Invocation(action: .list)) == nil)
        #expect(try Runner(provider: fake).run(Invocation(action: .list, json: true)) == "[\n\n]")
    }

    @Test func jsonActionReportsNewState() throws {
        let fake = FakeDeviceProvider(devices: Fixtures.earbudsDefault)
        let output = try #require(try Runner(provider: fake).run(Invocation(target: .builtin, json: true)))
        #expect(output.contains("\"performed\" : true"))
        #expect(output.contains("\"muted\" : true"))
    }
}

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

    @Test func mutesSpeakerWhileHeadphonesArePluggedIn() throws {
        let fake = FakeDeviceProvider(devices: Fixtures.headphonesPluggedIn)
        _ = try Runner(provider: fake).run(Invocation(target: .builtin))
        #expect(fake.setMuteCalls.map(\.id) == [Fixtures.builtin.id])
        #expect(fake.devices.first { $0.id == Fixtures.headphoneJack.id }?.muted == false)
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
        #expect(!output.contains("performed"))
        #expect(output.contains("\"muted\" : true"))
    }
}

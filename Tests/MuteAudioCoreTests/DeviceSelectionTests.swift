import Testing
@testable import MuteAudioCore

@Suite struct DeviceSelectionTests {
    @Test func resolvesDefaultAndBuiltin() throws {
        #expect(try DeviceSelection.resolve(.defaultOutput, in: Fixtures.earbudsDefault) == Fixtures.bluetooth)
        #expect(try DeviceSelection.resolve(.builtin, in: Fixtures.earbudsDefault) == Fixtures.builtin)
    }

    @Test func missingDefaultOrBuiltinIsNoMatch() {
        #expect(throws: MuteAudioError.noMatchingDevice("no default output device")) {
            try DeviceSelection.resolve(.defaultOutput, in: [Fixtures.builtin])
        }
        #expect(throws: MuteAudioError.noMatchingDevice("no built-in output device")) {
            try DeviceSelection.resolve(.builtin, in: [Fixtures.bluetooth, Fixtures.usb])
        }
    }

    @Test func matchesUIDThenNameIgnoringCase() throws {
        #expect(try DeviceSelection.resolve(.device("usb-dac-1"), in: Fixtures.earbudsDefault) == Fixtures.usb)
        #expect(try DeviceSelection.resolve(.device("usb dac"), in: Fixtures.earbudsDefault) == Fixtures.usb)
    }

    @Test func prefersUIDOverName() throws {
        var other = Fixtures.usb
        other.id = 9
        other.uid = "other"
        other.name = "usb-dac-1"
        #expect(try DeviceSelection.resolve(.device("usb-dac-1"), in: [other, Fixtures.usb]) == Fixtures.usb)
    }

    @Test func unknownDeviceIsNoMatch() {
        #expect {
            try DeviceSelection.resolve(.device("nope"), in: Fixtures.earbudsDefault)
        } throws: { ($0 as? MuteAudioError)?.exitCode == 3 }
    }

    @Test func ambiguousNameIsUsageError() {
        var twin = Fixtures.usb
        twin.id = 4
        twin.uid = "usb-dac-2"
        #expect {
            try DeviceSelection.resolve(.device("USB DAC"), in: [Fixtures.usb, twin])
        } throws: { error in
            guard case .usage(let message) = error as? MuteAudioError else { return false }
            return message.contains("usb-dac-1") && message.contains("usb-dac-2")
        }
    }
}

import Testing
@testable import MuteAudioCore

@Suite struct CoreLogicTests {
    @Test func muteElementSelection() {
        #expect(MuteElements.select(mainSettable: true, channelSettable: []) == [0])
        #expect(MuteElements.select(mainSettable: true, channelSettable: [false, false]) == [0])
        #expect(MuteElements.select(mainSettable: false, channelSettable: [true, true]) == [1, 2])
        #expect(MuteElements.select(mainSettable: false, channelSettable: [true]) == [1])
        #expect(MuteElements.select(mainSettable: false, channelSettable: [true, false]) == nil)
        #expect(MuteElements.select(mainSettable: false, channelSettable: []) == nil)
    }

    @Test func exitCodes() {
        #expect(MuteAudioError.coreAudio("x", -1).exitCode == 1)
        #expect(MuteAudioError.usage("x").exitCode == 2)
        #expect(MuteAudioError.noMatchingDevice("x").exitCode == 3)
        #expect(MuteAudioError.muteNotSupported("x").exitCode == 4)
        #expect(MuteAudioError.conditionNotMet("x").exitCode == 5)
        #expect(MuteAudioError.coreAudio("read failed", -50).message == "read failed (OSStatus -50)")
    }

    @Test func dataSourceCodes() {
        #expect(DataSource(code: 0x6973_706B) == .speaker)
        #expect(DataSource(code: 0x6864_706E) == .headphones)
        #expect(DataSource(code: 0x6C69_6E65) == .other("line"))
        #expect(DataSource(code: 0x0000_0001).label == "0x1")
    }
}

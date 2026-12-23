import Foundation
import Testing
@testable import MuteAudioCore

@Suite struct FormattingTests {
    @Test func statusText() {
        #expect(Formatting.statusText(Fixtures.builtin) == """
            device:    Built-in Output
            uid:       BuiltInOutput
            transport: builtin
            source:    speaker
            muted:     false
            """)
        #expect(Formatting.statusText(Fixtures.usb).hasSuffix("source:    -\nmuted:     unknown"))
    }

    @Test func listTextMarksDefault() {
        let lines = Formatting.listText(Fixtures.earbudsDefault).split(separator: "\n")
        #expect(lines.count == 3)
        #expect(lines[0].hasPrefix("  Built-in Output"))
        #expect(lines[1].hasPrefix("* Wireless Earbuds  [bluetooth]"))
        #expect(lines[2].hasSuffix("muted: unknown"))
    }

    @Test func statusJSONUsesNullForUnknown() throws {
        let object = try jsonObject(Formatting.statusJSON(Fixtures.usb)) as? [String: Any]
        #expect(object?["device"] as? String == "USB DAC")
        #expect(object?["source"] is NSNull)
        #expect(object?["muted"] is NSNull)
        #expect(object?["isDefault"] == nil)
    }

    @Test func listJSONAddsIsDefault() throws {
        let array = try jsonObject(Formatting.listJSON(Fixtures.earbudsDefault)) as? [[String: Any]]
        #expect(array?.map { $0["isDefault"] as? Bool } == [false, true, false])
    }

    @Test func actionJSON() throws {
        let object = try jsonObject(Formatting.actionJSON(.unmute, performed: false, device: Fixtures.builtin)) as? [String: Any]
        #expect(object?["action"] as? String == "unmute")
        #expect(object?["performed"] as? Bool == false)
        #expect((object?["device"] as? [String: Any])?["uid"] as? String == "BuiltInOutput")
    }

    private func jsonObject(_ text: String) throws -> Any {
        try JSONSerialization.jsonObject(with: Data(text.utf8))
    }
}

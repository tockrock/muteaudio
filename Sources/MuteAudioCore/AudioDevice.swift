/// An output audio device as seen by muteaudio.
public struct AudioDevice: Equatable, Sendable {
    /// The CoreAudio object ID. Only meaningful to the provider that created it.
    public var id: UInt32
    public var uid: String
    public var name: String
    public var transport: TransportType
    /// The active output data source, or nil if the device has none.
    public var source: DataSource?
    /// The mute state, or nil if the device has no readable mute.
    public var muted: Bool?
    public var isDefault: Bool

    public init(
        id: UInt32,
        uid: String,
        name: String,
        transport: TransportType,
        source: DataSource? = nil,
        muted: Bool? = nil,
        isDefault: Bool = false
    ) {
        self.id = id
        self.uid = uid
        self.name = name
        self.transport = transport
        self.source = source
        self.muted = muted
        self.isDefault = isDefault
    }
}

/// Transport type labels used in `--list` and `--status` output.
public enum TransportType: String, Equatable, Sendable {
    case builtin, bluetooth, usb, hdmi, displayport, thunderbolt, airplay, virtual, aggregate, other
}

/// The active source of a device with several outputs, such as the built-in speaker and headphone jack.
public enum DataSource: Equatable, Sendable {
    case speaker
    case headphones
    /// Any other source, labelled by its four-character code.
    case other(String)

    public init(code: UInt32) {
        switch code {
        case 0x6973_706B: self = .speaker      // 'ispk'
        case 0x6864_706E: self = .headphones   // 'hdpn'
        default: self = .other(fourCharacterString(code))
        }
    }

    public var label: String {
        switch self {
        case .speaker: "speaker"
        case .headphones: "headphones"
        case .other(let code): code
        }
    }
}

/// Renders a four-character code as text, or as hex if it is not printable ASCII.
func fourCharacterString(_ code: UInt32) -> String {
    let bytes = [24, 16, 8, 0].map { UInt8((code >> $0) & 0xFF) }
    guard bytes.allSatisfy({ (0x20...0x7E).contains($0) }) else {
        return "0x" + String(code, radix: 16)
    }
    return String(decoding: bytes, as: UTF8.self)
}

/// Names an Audio Unit by its three four-letter codes, such as `aumu Ppno Mdrt`, so a choice can be saved
/// and found again after the app restarts. Saved as hexadecimal, since codes may contain spaces.
public struct PluginID: Hashable, Codable, Sendable, CustomStringConvertible {
    public let type: UInt32
    public let subtype: UInt32
    public let manufacturer: UInt32

    public init(type: UInt32, subtype: UInt32, manufacturer: UInt32) {
        self.type = type
        self.subtype = subtype
        self.manufacturer = manufacturer
    }

    /// Reads the form written by `saved`.
    public init?(saved text: String) {
        let parts = text.split(separator: "-").compactMap { UInt32($0, radix: 16) }
        guard parts.count == 3 else { return nil }
        self.init(type: parts[0], subtype: parts[1], manufacturer: parts[2])
    }

    public var saved: String { [type, subtype, manufacturer].map { String($0, radix: 16) }.joined(separator: "-") }

    public var description: String { [type, subtype, manufacturer].map(Self.text).joined(separator: " ") }

    /// Apple's own instruments, shown apart from the ones the learner installed.
    public var isApple: Bool { manufacturer == Self.code("appl") }

    /// Four bytes as text, for example 0x61756D75 → "aumu".
    public static func text(_ code: UInt32) -> String {
        String(decoding: [24, 16, 8, 0].map { UInt8((code >> $0) & 0xFF) }, as: UTF8.self)
    }

    public static func code(_ text: String) -> UInt32? {
        let bytes = Array(text.utf8)
        guard bytes.count == 4 else { return nil }
        return bytes.reduce(0) { $0 << 8 | UInt32($1) }
    }
}

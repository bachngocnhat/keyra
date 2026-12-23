import Foundation

/// Languages the app speaks. Vietnamese is the source; the others are looked up by the Vietnamese text.
public enum Language: String, CaseIterable, Identifiable, Sendable {
    case vi, en, zhHans = "zh-Hans", es, hi, ar, fr, pt, ru, ja, de

    public var id: String { rawValue }

    /// Each language in its own words, so anyone can find theirs.
    public var nativeName: String {
        switch self {
        case .vi: "Tiếng Việt"
        case .en: "English"
        case .zhHans: "简体中文"
        case .es: "Español"
        case .hi: "हिन्दी"
        case .ar: "العربية"
        case .fr: "Français"
        case .pt: "Português"
        case .ru: "Русский"
        case .ja: "日本語"
        case .de: "Deutsch"
        }
    }

    /// The first supported language in a list like `Locale.preferredLanguages`, or English.
    public static func preferred(_ identifiers: [String]) -> Language {
        for identifier in identifiers {
            let code = identifier.lowercased()
            if code.hasPrefix("zh") { return .zhHans }
            if let match = allCases.first(where: { code == $0.rawValue || code.hasPrefix($0.rawValue + "-") }) { return match }
        }
        return .en
    }
}

public enum Localization {
    /// Set by the app at launch and when the learner picks another language.
    nonisolated(unsafe) public static var language: Language = .vi

    private static let tables: [Language: [String: String]] = [
        .en: parse(en), .zhHans: parse(zhHans), .es: parse(es), .hi: parse(hi), .ar: parse(ar),
        .fr: parse(fr), .pt: parse(pt), .ru: parse(ru), .ja: parse(ja), .de: parse(de),
    ]

    public static func table(_ language: Language) -> [String: String] { tables[language] ?? [:] }

    public static func lookup(_ key: String, in language: Language = language) -> String? {
        language == .vi ? nil : tables[language]?[key]
    }

    /// Tables are kept as `key<TAB>value` lines, with `\n` for line breaks, so they compile quickly.
    static func parse(_ text: String) -> [String: String] {
        var table: [String: String] = [:]
        for line in text.split(separator: "\n", omittingEmptySubsequences: true) {
            let parts = line.split(separator: "\t", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2 else { continue }
            func unescape(_ part: Substring) -> String { part.replacingOccurrences(of: "\\n", with: "\n") }
            table[unescape(parts[0])] = unescape(parts[1])
        }
        return table
    }
}

/// Text written in Vietnamese, with `\(value)` parts that become `{0}`, `{1}`… in the lookup key,
/// so translations can move them around.
public struct LocalizedText: ExpressibleByStringInterpolation, Sendable {
    public private(set) var key = ""
    public private(set) var arguments: [String] = []

    public init(stringLiteral value: String) { key = value }

    public init(stringInterpolation: Interpolation) {
        key = stringInterpolation.key
        arguments = stringInterpolation.arguments
    }

    public struct Interpolation: StringInterpolationProtocol {
        var key = ""
        var arguments: [String] = []

        public init(literalCapacity: Int, interpolationCount: Int) {}

        public mutating func appendLiteral(_ literal: String) { key += literal }

        public mutating func appendInterpolation<T>(_ value: T) {
            key += "{\(arguments.count)}"
            arguments.append(String(describing: value))
        }
    }

    public var resolved: String {
        var result = Localization.lookup(key) ?? key
        for (index, argument) in arguments.enumerated() {
            result = result.replacingOccurrences(of: "{\(index)}", with: argument)
        }
        return result
    }
}

/// Translates text written in the source code: `L("Đúng \(count)")`.
public func L(_ text: LocalizedText) -> String { text.resolved }

/// Translates text decided at run time, such as a song title kept in the library.
public func tr(_ key: String) -> String { Localization.lookup(key) ?? key }

/// Marks Vietnamese text for translation without translating it yet; look it up later with `tr`.
public func LKey(_ key: String) -> String { key }

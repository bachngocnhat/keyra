import XCTest
@testable import KeyraCore

final class LocalizationTests: XCTestCase {
    override func tearDown() { Localization.language = .vi }

    func testInterpolationBecomesNumberedKey() {
        let count = 3, name = "C"
        let text: LocalizedText = "Đúng \(count) lần ở \(name)"
        XCTAssertEqual(text.key, "Đúng {0} lần ở {1}")
        XCTAssertEqual(text.arguments, ["3", "C"])
        // Without a translation the Vietnamese comes back with the values filled in.
        Localization.language = .vi
        XCTAssertEqual(L("Đúng \(count) lần ở \(name)"), "Đúng 3 lần ở C")
    }

    func testTablesParseLinesAndLineBreaks() {
        let table = Localization.parse("Một\tOne\nHai {0}\t{0} two\\nlines\nbroken line\n")
        XCTAssertEqual(table, ["Một": "One", "Hai {0}": "{0} two\nlines"])
    }

    func testEveryTableKeepsItsPlaceholders() {
        for language in Language.allCases where language != .vi {
            for (key, value) in Localization.table(language) {
                XCTAssertEqual(placeholders(key), placeholders(value), "\(language): \(key)")
            }
        }
    }

    private func placeholders(_ text: String) -> [String] {
        (0..<10).map { "{\($0)}" }.filter(text.contains)
    }

    func testPreferredLanguage() {
        XCTAssertEqual(Language.preferred(["en-VN", "vi-VN"]), .en)
        XCTAssertEqual(Language.preferred(["zh-Hant-TW"]), .zhHans)
        XCTAssertEqual(Language.preferred(["pt-BR"]), .pt)
        XCTAssertEqual(Language.preferred(["ko-KR", "ar-EG"]), .ar)
        XCTAssertEqual(Language.preferred(["ko-KR"]), .en)
    }
}

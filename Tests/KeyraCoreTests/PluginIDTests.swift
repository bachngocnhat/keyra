import XCTest
@testable import KeyraCore

final class PluginIDTests: XCTestCase {
    func testCodesRoundTrip() throws {
        XCTAssertEqual(PluginID.code("aumu"), 0x6175_6D75)
        XCTAssertEqual(PluginID.text(0x6175_6D75), "aumu")
        let id = PluginID(type: PluginID.code("aumu")!, subtype: PluginID.code("dls ")!, manufacturer: PluginID.code("appl")!)
        XCTAssertEqual(id.description, "aumu dls  appl")
        XCTAssertTrue(id.isApple)
        XCTAssertEqual(PluginID(saved: id.saved), id)
    }

    func testRejectsMalformedText() {
        XCTAssertNil(PluginID(saved: "6175"))
        XCTAssertNil(PluginID(saved: "zz-yy-xx"))
        XCTAssertNil(PluginID(saved: ""))
        XCTAssertNil(PluginID.code("toolong"))
    }
}

import Foundation
import XCTest
@testable import KeyraCore

final class LearningTests: XCTestCase {
    func testHandPartKeepsFingersAndTime() {
        let piece = Piece(id: "p", title: "", steps: [
            Step([48, 60], fingers: [5, 1], beats: 1),
            Step([50], fingers: [4], beats: 1),
            Step([62], fingers: [2], beats: 2),
        ])
        let right = piece.part(.right)
        XCTAssertEqual(right.steps, [Step([60], fingers: [1], beats: 2), Step([62], fingers: [2], beats: 2)])
        XCTAssertEqual(piece.part(.left).steps.map(\.notes), [[48], [50]])
        XCTAssertEqual(piece.part(.both), piece)
        // Every exercise for one hand keeps its notes when that hand is chosen.
        let fiveRight = Library.exercises.first { $0.id == "five-right" }!
        XCTAssertEqual(fiveRight.part(.right), fiveRight)
    }

    func testReviewsSpreadOut() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
        func day(_ number: Int) -> Date { Date(timeIntervalSince1970: Double(number) * 86400 + 3600) }

        var data = PlayerData()
        data.finishedPiece("twinkle", on: day(0), calendar: calendar)
        XCTAssertEqual(data.dueReviews(on: day(0), calendar: calendar), [])
        XCTAssertEqual(data.dueReviews(on: day(1), calendar: calendar), ["twinkle"])

        // Playing again before it is due does not stretch the wait.
        data.finishedPiece("twinkle", on: day(0), calendar: calendar)
        XCTAssertEqual(data.reviews["twinkle"]?.interval, 1)

        data.finishedPiece("twinkle", on: day(1), calendar: calendar)
        XCTAssertEqual(data.reviews["twinkle"]?.interval, 3)
        XCTAssertEqual(data.dueReviews(on: day(3), calendar: calendar), [])
        XCTAssertEqual(data.dueReviews(on: day(4), calendar: calendar), ["twinkle"])

        data.finishedPiece("ode", on: day(0), calendar: calendar)
        XCTAssertEqual(data.dueReviews(on: day(4), calendar: calendar), ["ode", "twinkle"], "the longest overdue comes first")

        let saved = try JSONDecoder().decode(PlayerData.self, from: JSONEncoder().encode(data))
        XCTAssertEqual(saved, data)
    }
}

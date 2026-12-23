import Foundation

/// What to practise today, picked from the practice notebook like a teacher would at the start of a lesson.
public enum CourseReview {
    public enum Item: Equatable, Sendable {
        /// A bar that keeps going wrong in a piece.
        case troubleBar(pieceID: String, bar: Int)
        /// A piece with stars that has not been played for a while.
        case revisit(pieceID: String, days: Int)
        /// A piece one or two stars away from three.
        case polish(pieceID: String, stars: Int)
        /// The lesson to learn next.
        case nextLesson(lessonID: String)

        public var pieceID: String? {
            switch self {
            case let .troubleBar(id, _), let .revisit(id, _), let .polish(id, _): id
            case .nextLesson: nil
            }
        }
    }

    /// Days without playing before a piece is worth revisiting.
    public static let forgetting = 7

    /// Up to `limit` suggestions, one per piece: trouble spots first, then old pieces, then stars to win,
    /// and the next lesson when there is room.
    public static func today(lessons: [CourseLesson], stars: [String: Int], journal: [String: PieceLog],
                             now: Date = Date(), limit: Int = 3) -> [Item] {
        let pieces = lessons.flatMap(\.pieces).map(\.id) + journal.keys.filter { id in !lessons.contains { $0.pieces.contains { $0.id == id } } }.sorted()
        func lastPlayed(_ id: String) -> Date? { journal[id]?.attempts.last?.date }
        var items: [Item] = []
        var used: Set<String> = []
        func add(_ item: Item) {
            guard items.count < limit, let id = item.pieceID, !used.contains(id) else { return }
            used.insert(id)
            items.append(item)
        }

        // Fresh trouble first: the most recently practised pieces with a bar that keeps slipping.
        let troubled = pieces.filter { !(journal[$0]?.troubleBars.isEmpty ?? true) }
            .sorted { (lastPlayed($0) ?? .distantPast) > (lastPlayed($1) ?? .distantPast) }
        for id in troubled.prefix(2) {
            if let bar = journal[id]?.troubleBars.first { add(.troubleBar(pieceID: id, bar: bar)) }
        }
        // Then a piece that has not been played for a while, the oldest first.
        let stale = pieces.compactMap { id -> (String, Int)? in
            guard (stars[id] ?? 0) > 0, let date = lastPlayed(id) else { return nil }
            let days = Calendar.current.dateComponents([.day], from: date, to: now).day ?? 0
            return days >= forgetting ? (id, days) : nil
        }
        .sorted { $0.1 > $1.1 }
        if let (id, days) = stale.first { add(.revisit(pieceID: id, days: days)) }
        // Then stars within reach, on pieces played lately.
        let polish = pieces.filter { (1...2).contains(stars[$0] ?? 0) }
            .sorted { (lastPlayed($0) ?? .distantPast) > (lastPlayed($1) ?? .distantPast) }
        for id in polish where items.count < limit - 1 { add(.polish(pieceID: id, stars: stars[id] ?? 0)) }
        // And always the way forward, when the course is not finished.
        if items.count < limit, let next = lessons.indices.last(where: { Course.isOpen($0, lessons: lessons, stars: stars) }),
           lessons[next].pieces.contains(where: { (stars[$0.id] ?? 0) == 0 }) {
            items.append(.nextLesson(lessonID: lessons[next].id))
        }
        return items
    }

    /// True when every piece of every lesson has at least `stars` stars.
    public static func isFinished(lessons: [CourseLesson], stars: [String: Int], atLeast minimum: Int = 1) -> Bool {
        !lessons.isEmpty && lessons.allSatisfy { $0.pieces.allSatisfy { (stars[$0.id] ?? 0) >= minimum } }
    }
}

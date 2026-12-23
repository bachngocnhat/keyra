import Foundation

public struct NoteStat: Codable, Equatable, Sendable {
    public var correct = 0
    public var wrong = 0
    public init(correct: Int = 0, wrong: Int = 0) { self.correct = correct; self.wrong = wrong }
}

public struct PracticeDay: Codable, Equatable, Sendable {
    public var seconds = 0.0
    public var counts: [String: Int] = [:]
    public init() {}
}

/// When a finished piece was last played, and how many days to wait before playing it again.
public struct Review: Codable, Equatable, Sendable {
    public var last: Date
    public var interval: Int

    public init(last: Date, interval: Int) { self.last = last; self.interval = interval }

    /// Waits grow each time a piece is played again once it is due.
    public static let intervals = [1, 3, 7, 14, 30, 60]
}

/// The best Falling Notes result for one song.
public struct SongBest: Codable, Equatable, Sendable {
    public var score: Int
    public var stars: Int
    /// Share of notes hit, 0 to 100.
    public var accuracy: Int

    public init(score: Int, stars: Int, accuracy: Int) { self.score = score; self.stars = stars; self.accuracy = accuracy }

    /// Keeps the better of each value, so a high score and three stars can come from different rounds.
    public func merged(with other: SongBest) -> SongBest {
        SongBest(score: max(score, other.score), stars: max(stars, other.stars), accuracy: max(accuracy, other.accuracy))
    }
}

/// Everything saved between launches.
public struct PlayerData: Codable, Equatable, Sendable {
    public var weakness: [Int: Int] = [:]
    public var noteStats: [Int: NoteStat] = [:]
    public var scores: [String: Int] = [:]
    public var completed: Set<String> = []
    public var days: [String: PracticeDay] = [:]
    public var takes: [Take] = []
    /// Spaced review of finished pieces, by piece id.
    public var reviews: [String: Review] = [:]
    /// Best stars, 1 to 3, per course piece.
    public var stars: [String: Int] = [:]
    /// The practice log of each course piece, for the notebook.
    public var journal: [String: PieceLog] = [:]
    /// The fastest even tempo reached in each finger exercise, in BPM.
    public var drillTempo: [String: Int] = [:]
    /// The best Falling Notes round per song.
    public var songBests: [String: SongBest] = [:]

    public init() {}

    private enum CodingKeys: String, CodingKey { case weakness, noteStats, scores, completed, days, takes, reviews, stars, journal, drillTempo, songBests }
    private enum OldKeys: String, CodingKey { case bestGameScore }

    /// Tolerates missing fields, so files from earlier versions still load.
    public init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        weakness = try box.decodeIfPresent([Int: Int].self, forKey: .weakness) ?? [:]
        noteStats = try box.decodeIfPresent([Int: NoteStat].self, forKey: .noteStats) ?? [:]
        scores = try box.decodeIfPresent([String: Int].self, forKey: .scores) ?? [:]
        completed = try box.decodeIfPresent(Set<String>.self, forKey: .completed) ?? []
        days = try box.decodeIfPresent([String: PracticeDay].self, forKey: .days) ?? [:]
        takes = try box.decodeIfPresent([Take].self, forKey: .takes) ?? []
        reviews = try box.decodeIfPresent([String: Review].self, forKey: .reviews) ?? [:]
        stars = try box.decodeIfPresent([String: Int].self, forKey: .stars) ?? [:]
        journal = try box.decodeIfPresent([String: PieceLog].self, forKey: .journal) ?? [:]
        drillTempo = try box.decodeIfPresent([String: Int].self, forKey: .drillTempo) ?? [:]
        songBests = try box.decodeIfPresent([String: SongBest].self, forKey: .songBests) ?? [:]
        let old = try decoder.container(keyedBy: OldKeys.self)
        if scores["fallingNotes"] == nil, let best = try old.decodeIfPresent(Int.self, forKey: .bestGameScore), best > 0 {
            scores["fallingNotes"] = best
        }
    }

    public static func key(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    public func day(_ date: Date = Date()) -> PracticeDay { days[Self.key(for: date)] ?? PracticeDay() }

    public mutating func updateDay(_ date: Date = Date(), _ change: (inout PracticeDay) -> Void) {
        change(&days[Self.key(for: date), default: PracticeDay()])
    }

    private static func days(from start: Date, to end: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: start), to: calendar.startOfDay(for: end)).day ?? 0
    }

    /// Notes that a piece was finished. Playing it again once it is due makes the next wait longer.
    public mutating func finishedPiece(_ id: String, on date: Date = Date(), calendar: Calendar = .current) {
        guard let review = reviews[id] else {
            reviews[id] = Review(last: date, interval: Review.intervals[0])
            return
        }
        let isDue = Self.days(from: review.last, to: date, calendar: calendar) >= review.interval
        let next = isDue ? Review.intervals.first { $0 > review.interval } ?? Review.intervals[Review.intervals.count - 1] : review.interval
        reviews[id] = Review(last: date, interval: next)
    }

    /// Pieces due for review on `date`, the longest overdue first.
    public func dueReviews(on date: Date = Date(), calendar: Calendar = .current) -> [String] {
        reviews.compactMap { id, review -> (String, Int)? in
            let overdue = Self.days(from: review.last, to: date, calendar: calendar) - review.interval
            return overdue >= 0 ? (id, overdue) : nil
        }
        .sorted { ($1.1, $0.0) < ($0.1, $1.0) }
        .map(\.0)
    }

    public func total(_ activity: String) -> Int { days.values.reduce(0) { $0 + ($1.counts[activity] ?? 0) } }

    /// Consecutive days with practice, ending today or yesterday.
    public func streak(today: Date = Date(), calendar: Calendar = .current) -> Int {
        func practised(_ offset: Int) -> Bool {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return false }
            return (days[Self.key(for: date, calendar: calendar)]?.seconds ?? 0) > 0
        }
        var offset = practised(0) ? 0 : 1
        let start = offset
        while practised(offset) { offset += 1 }
        return offset - start
    }

    public var experience: Int {
        noteStats.values.reduce(0) { $0 + $1.correct } + completed.count * 50
    }

    public var level: Int { Int((Double(experience) / 50).squareRoot()) + 1 }

    public var badges: [(title: String, detail: String, earned: Bool)] {
        let correct = noteStats.values.reduce(0) { $0 + $1.correct }
        let minutes = days.values.reduce(0) { $0 + $1.seconds } / 60
        return [
            (L("Nốt đầu tiên"), L("Nhấn đúng 1 nốt"), correct >= 1),
            (L("Trăm nốt"), L("Nhấn đúng 100 nốt"), correct >= 100),
            (L("Nghìn nốt"), L("Nhấn đúng 1.000 nốt"), correct >= 1000),
            (L("Ba ngày liền"), L("Luyện 3 ngày liên tiếp"), streak() >= 3),
            (L("Một tuần"), L("Luyện 7 ngày liên tiếp"), streak() >= 7),
            (L("Một giờ"), L("Luyện tổng cộng 60 phút"), minutes >= 60),
            (L("Bài hát đầu"), L("Hoàn thành một bài hát"), !completed.isDisjoint(with: Library.songs.map(\.id))),
            (L("Đủ mười ngón"), L("Hoàn thành 11 bài luyện ngón đầu tiên"), completed.isSuperset(of: Library.classicExercises.map(\.id))),
            (L("Mười ngón vàng"), L("Hoàn thành mọi bài luyện ngón"), completed.isSuperset(of: Library.exercises.map(\.id))),
            (L("Xạ thủ"), L("300 điểm Bắn nốt"), (scores["shooter"] ?? 0) >= 300),
            (L("Tai thính"), L("Nhớ được 6 vòng Nhại theo"), (scores["echo"] ?? 0) >= 6),
        ]
    }
}

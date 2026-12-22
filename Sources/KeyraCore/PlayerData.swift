import Foundation

public struct NoteStat: Codable, Equatable, Sendable {
    public var correct = 0
    public var wrong = 0
    public init() {}
}

public struct PracticeDay: Codable, Equatable, Sendable {
    public var seconds = 0.0
    public var counts: [String: Int] = [:]
    public init() {}
}

/// Everything saved between launches.
public struct PlayerData: Codable, Equatable, Sendable {
    public var weakness: [Int: Int] = [:]
    public var noteStats: [Int: NoteStat] = [:]
    public var scores: [String: Int] = [:]
    public var completed: Set<String> = []
    public var days: [String: PracticeDay] = [:]
    public var takes: [Take] = []

    public init() {}

    private enum CodingKeys: String, CodingKey { case weakness, noteStats, scores, completed, days, takes }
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
            ("Nốt đầu tiên", "Nhấn đúng 1 nốt", correct >= 1),
            ("Trăm nốt", "Nhấn đúng 100 nốt", correct >= 100),
            ("Nghìn nốt", "Nhấn đúng 1.000 nốt", correct >= 1000),
            ("Ba ngày liền", "Luyện 3 ngày liên tiếp", streak() >= 3),
            ("Một tuần", "Luyện 7 ngày liên tiếp", streak() >= 7),
            ("Một giờ", "Luyện tổng cộng 60 phút", minutes >= 60),
            ("Bài hát đầu", "Hoàn thành một bài hát", !completed.isDisjoint(with: Library.songs.map(\.id))),
            ("Đủ mười ngón", "Hoàn thành mọi bài luyện ngón", completed.isSuperset(of: Library.exercises.map(\.id))),
            ("Xạ thủ", "300 điểm Bắn nốt", (scores["shooter"] ?? 0) >= 300),
            ("Tai thính", "Nhớ được 6 vòng Nhại theo", (scores["echo"] ?? 0) >= 6),
        ]
    }
}

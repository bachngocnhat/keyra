import AppKit
import KeyraCore

enum Screen: String, CaseIterable, Identifiable {
    case today, roadmap, stats
    case findNote, staff, exercises, scales, songs, rhythm
    case chords, progressions, circle, freePlay
    case ear, theory
    case fallingNotes, shooter, echo, chordTower, scaleRace, dynamics
    case studio

    var id: Self { self }

    static let sections: [(title: String, screens: [Screen])] = [
        ("Của bạn", [.today, .roadmap, .stats]),
        ("Luyện tập", [.findNote, .staff, .exercises, .scales, .songs, .rhythm]),
        ("Hợp âm và nhạc lý", [.chords, .progressions, .circle, .ear, .theory]),
        ("Game", [.fallingNotes, .shooter, .echo, .chordTower, .scaleRace, .dynamics]),
        ("Sáng tạo", [.freePlay, .studio]),
    ]
    static let games: Set<Screen> = [.fallingNotes, .shooter, .echo, .chordTower, .scaleRace, .dynamics]

    var title: String { info.title }
    var icon: String { info.icon }

    private var info: (title: String, icon: String) {
        switch self {
        case .today: ("Hôm nay", "sun.max")
        case .roadmap: ("Lộ trình", "map")
        case .stats: ("Tiến bộ", "chart.bar")
        case .findNote: ("Tìm nốt", "scope")
        case .staff: ("Đọc khuông nhạc", "music.note.list")
        case .exercises: ("Luyện ngón", "hand.raised")
        case .scales: ("Âm giai", "stairs")
        case .songs: ("Bài hát", "music.note")
        case .rhythm: ("Tiết tấu", "metronome")
        case .chords: ("Thư viện hợp âm", "pianokeys")
        case .progressions: ("Vòng hợp âm", "arrow.triangle.2.circlepath")
        case .circle: ("Vòng bậc 5", "circle.dashed")
        case .freePlay: ("Chơi tự do", "sparkles")
        case .ear: ("Cảm âm", "ear")
        case .theory: ("Nhạc lý", "book")
        case .fallingNotes: ("Nốt rơi", "arrow.down.to.line")
        case .shooter: ("Bắn nốt", "bolt")
        case .echo: ("Nhại theo", "repeat")
        case .chordTower: ("Xây tháp hợp âm", "square.stack.3d.up")
        case .scaleRace: ("Đua âm giai", "flag.checkered")
        case .dynamics: ("Mạnh hay nhẹ", "waveform")
        case .studio: ("Phòng thu", "record.circle")
        }
    }

    /// Screens without a big illustrated card of their own get a slim banner on top.
    var hasBanner: Bool {
        [.findNote, .staff, .exercises, .scales, .songs, .rhythm, .chords, .progressions, .circle, .ear, .freePlay].contains(self)
    }

    /// Screens that need several keys held at once.
    var needsHeldChords: Bool { [.chords, .chordTower, .freePlay].contains(self) }
}

extension Hand {
    var title: String {
        switch self {
        case .both: "Cả hai tay"
        case .right: "Tay phải"
        case .left: "Tay trái"
        }
    }
}

enum Appearance: String, CaseIterable {
    case system, light, dark

    var title: String {
        switch self {
        case .system: "Theo máy"
        case .light: "Sáng"
        case .dark: "Tối"
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

struct Instrument: Hashable {
    let name: String
    let program: Int

    static let builtIn = [
        Instrument(name: "Piano", program: 0), Instrument(name: "Piano sáng", program: 1),
        Instrument(name: "Piano điện", program: 4), Instrument(name: "Harpsichord", program: 6),
        Instrument(name: "Hộp nhạc", program: 10), Instrument(name: "Vibraphone", program: 11),
        Instrument(name: "Organ nhà thờ", program: 19), Instrument(name: "Accordion", program: 21),
        Instrument(name: "Guitar", program: 24), Instrument(name: "Guitar điện", program: 27),
        Instrument(name: "Violin", program: 40), Instrument(name: "Dàn dây", program: 48),
        Instrument(name: "Dàn hợp xướng", program: 52), Instrument(name: "Trumpet", program: 56),
        Instrument(name: "Saxophone", program: 65), Instrument(name: "Sáo", program: 73),
        Instrument(name: "Synth lead", program: 81), Instrument(name: "Synth pad", program: 88),
    ]
}

/// One step of the learning path.
struct Milestone: Identifiable {
    let id: Int
    let title: String
    let screen: Screen
    let isDone: (PlayerData) -> Bool

    static let all: [Milestone] = {
        func score(_ screen: Screen, _ value: Int) -> (PlayerData) -> Bool { { ($0.scores[screen.rawValue] ?? 0) >= value } }
        func total(_ screen: Screen, _ value: Int) -> (PlayerData) -> Bool { { $0.total(screen.rawValue) >= value } }
        func done(_ id: String) -> (PlayerData) -> Bool { { $0.completed.contains(id) } }
        let list: [(String, Screen, (PlayerData) -> Bool)] = [
            ("Tìm đúng 20 nốt trắng", .findNote, total(.findNote, 20)),
            ("Năm ngón, tay phải", .exercises, done("five-right")),
            ("Năm ngón, tay trái", .exercises, done("five-left")),
            ("Bài hát đầu tiên: Twinkle Twinkle", .songs, done("twinkle")),
            ("Gõ đúng 3 mẫu tiết tấu", .rhythm, total(.rhythm, 3)),
            ("Luồn ngón cái", .exercises, done("thumb-under")),
            ("Âm giai Đô trưởng", .scales, done("scale-major-0")),
            ("Đọc đúng 20 nốt trên khuông nhạc", .staff, total(.staff, 20)),
            ("Bấm đúng 10 hợp âm", .chords, total(.chords, 10)),
            ("Đạt 1.500 điểm Nốt rơi", .fallingNotes, score(.fallingNotes, 1500)),
            ("Hoàn thành một vòng hợp âm", .progressions, total(.progressions, 1)),
            ("Nghe đúng 20 câu cảm âm", .ear, total(.ear, 20)),
            ("Âm giai Sol trưởng", .scales, done("scale-major-7")),
            ("Hai tay cùng lúc", .exercises, done("both-hands")),
            ("Hanon số 1, tay phải", .exercises, done("hanon-right")),
            ("Hanon số 1, tay trái", .exercises, done("hanon-left")),
        ]
        return list.enumerated().map { Milestone(id: $0.offset, title: $0.element.0, screen: $0.element.1, isDone: $0.element.2) }
    }()
}

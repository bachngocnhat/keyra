import AppKit
import KeyraCore

enum Screen: String, CaseIterable, Identifiable {
    case today, roadmap, stats
    case course
    case findNote, staff, exercises, scales, songs, rhythm
    case chords, progressions, circle, freePlay
    case ear, theory
    case fallingNotes, shooter, echo, chordTower, scaleRace, dynamics
    case fireflies, frog, mountain, heartbeat
    case studio

    var id: Self { self }

    static var sections: [(title: String, screens: [Screen])] { [
        (L("Của bạn"), [.today, .roadmap, .stats]),
        (L("Luyện tập"), [.course, .findNote, .staff, .exercises, .scales, .songs, .rhythm]),
        (L("Hợp âm và nhạc lý"), [.chords, .progressions, .circle, .ear, .theory]),
        (L("Game"), [.fallingNotes, .shooter, .echo, .chordTower, .scaleRace, .dynamics, .fireflies, .frog, .mountain, .heartbeat]),
        (L("Sáng tạo"), [.freePlay, .studio]),
    ] }
    static let games: Set<Screen> = [.fallingNotes, .shooter, .echo, .chordTower, .scaleRace, .dynamics, .fireflies, .frog, .mountain, .heartbeat]

    var title: String { info.title }
    var icon: String { info.icon }

    private var info: (title: String, icon: String) {
        switch self {
        case .today: (L("Hôm nay"), "sun.max")
        case .roadmap: (L("Lộ trình"), "map")
        case .course: (L("Khóa học piano"), "graduationcap")
        case .stats: (L("Tiến bộ"), "chart.bar")
        case .findNote: (L("Tìm nốt"), "scope")
        case .staff: (L("Đọc khuông nhạc"), "music.note.list")
        case .exercises: (L("Luyện ngón"), "hand.raised")
        case .scales: (L("Âm giai"), "stairs")
        case .songs: (L("Bài hát"), "music.note")
        case .rhythm: (L("Tiết tấu"), "metronome")
        case .chords: (L("Thư viện hợp âm"), "pianokeys")
        case .progressions: (L("Vòng hợp âm"), "arrow.triangle.2.circlepath")
        case .circle: (L("Vòng bậc 5"), "circle.dashed")
        case .freePlay: (L("Chơi tự do"), "sparkles")
        case .ear: (L("Cảm âm"), "ear")
        case .theory: (L("Nhạc lý"), "book")
        case .fallingNotes: (L("Nốt rơi"), "arrow.down.to.line")
        case .shooter: (L("Bắn nốt"), "bolt")
        case .echo: (L("Nhại theo"), "repeat")
        case .chordTower: (L("Xây tháp hợp âm"), "square.stack.3d.up")
        case .scaleRace: (L("Đua âm giai"), "flag.checkered")
        case .dynamics: (L("Mạnh hay nhẹ"), "waveform")
        case .fireflies: (L("Bắt đom đóm"), "sparkle")
        case .frog: (L("Ếch qua sông"), "leaf")
        case .mountain: (L("Leo núi quãng"), "mountain.2")
        case .heartbeat: (L("Giữ nhịp tim"), "heart")
        case .studio: (L("Phòng thu"), "record.circle")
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
        case .both: L("Cả hai tay")
        case .right: L("Tay phải")
        case .left: L("Tay trái")
        }
    }
}

enum Appearance: String, CaseIterable {
    case system, light, dark

    var title: String {
        switch self {
        case .system: L("Theo máy")
        case .light: L("Sáng")
        case .dark: L("Tối")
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

    static var builtIn: [Instrument] { [
        Instrument(name: L("Piano"), program: 0), Instrument(name: L("Piano sáng"), program: 1),
        Instrument(name: L("Piano điện"), program: 4), Instrument(name: L("Harpsichord"), program: 6),
        Instrument(name: L("Hộp nhạc"), program: 10), Instrument(name: L("Vibraphone"), program: 11),
        Instrument(name: L("Organ nhà thờ"), program: 19), Instrument(name: L("Accordion"), program: 21),
        Instrument(name: L("Guitar"), program: 24), Instrument(name: L("Guitar điện"), program: 27),
        Instrument(name: L("Violin"), program: 40), Instrument(name: L("Dàn dây"), program: 48),
        Instrument(name: L("Dàn hợp xướng"), program: 52), Instrument(name: L("Trumpet"), program: 56),
        Instrument(name: L("Saxophone"), program: 65), Instrument(name: L("Sáo"), program: 73),
        Instrument(name: L("Synth lead"), program: 81), Instrument(name: L("Synth pad"), program: 88),
    ] }
}

/// One step of the learning path.
struct Milestone: Identifiable {
    let id: Int
    let title: String
    let screen: Screen
    let isDone: (PlayerData) -> Bool

    static var all: [Milestone] {
        func score(_ screen: Screen, _ value: Int) -> (PlayerData) -> Bool { { ($0.scores[screen.rawValue] ?? 0) >= value } }
        func total(_ screen: Screen, _ value: Int) -> (PlayerData) -> Bool { { $0.total(screen.rawValue) >= value } }
        func done(_ id: String) -> (PlayerData) -> Bool { { $0.completed.contains(id) } }
        let list: [(String, Screen, (PlayerData) -> Bool)] = [
            (L("Tìm đúng 20 nốt trắng"), .findNote, total(.findNote, 20)),
            (L("Năm ngón, tay phải"), .exercises, done("five-right")),
            (L("Năm ngón, tay trái"), .exercises, done("five-left")),
            (L("Bài hát đầu tiên: Twinkle Twinkle"), .songs, done("twinkle")),
            (L("Gõ đúng 3 mẫu tiết tấu"), .rhythm, total(.rhythm, 3)),
            (L("Luồn ngón cái"), .exercises, done("thumb-under")),
            (L("Âm giai Đô trưởng"), .scales, done("scale-major-0")),
            (L("Đọc đúng 20 nốt trên khuông nhạc"), .staff, total(.staff, 20)),
            (L("Bấm đúng 10 hợp âm"), .chords, total(.chords, 10)),
            (L("Đạt 1.500 điểm Nốt rơi"), .fallingNotes, score(.fallingNotes, 1500)),
            (L("Hoàn thành một vòng hợp âm"), .progressions, total(.progressions, 1)),
            (L("Nghe đúng 20 câu cảm âm"), .ear, total(.ear, 20)),
            (L("Âm giai Sol trưởng"), .scales, done("scale-major-7")),
            (L("Hai tay cùng lúc"), .exercises, done("both-hands")),
            (L("Hanon số 1, tay phải"), .exercises, done("hanon-right")),
            (L("Hanon số 1, tay trái"), .exercises, done("hanon-left")),
        ]
        return list.enumerated().map { Milestone(id: $0.offset, title: $0.element.0, screen: $0.element.1, isDone: $0.element.2) }
    }
}

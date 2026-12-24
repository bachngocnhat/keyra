import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

/// Reads a piano score saved as MusicXML (for example from MuseScore) into a `Score`, keeping bars,
/// lengths, ties, slurs, staccato, accents, fingers, dynamics, wedges, the sustain pedal, lyrics, key and time signature.
/// The first two staves become the right and left hand.
public enum MusicXML {
    public enum ReadError: Error, Equatable, CustomStringConvertible {
        case notXML
        case notPartwise
        case noNotes
        case unsupported(String)

        public var description: String {
            switch self {
            case .notXML: "the file is not readable XML"
            case .notPartwise: "only score-partwise MusicXML is supported"
            case .noNotes: "the score has no notes"
            case let .unsupported(what): "not supported: \(what)"
            }
        }
    }

    /// In a compressed .mxl file, where the score is: read from `META-INF/container.xml`.
    public static func rootfilePath(container: Data) -> String? {
        Element.parse(container)?.child("rootfiles")?.child("rootfile")?.attributes["full-path"]
    }

    public static func read(_ data: Data, id: String, fallbackTitle: String = "") throws -> Score {
        guard let root = Element.parse(data) else { throw ReadError.notXML }
        guard root.name == "score-partwise" else { throw ReadError.notPartwise }
        let title = root.child("work")?.child("work-title")?.text ?? root.child("movement-title")?.text ?? fallbackTitle
        let composer = root.child("identification")?.children.first { $0.name == "creator" && $0.attributes["type"] == "composer" }?.text ?? ""
        let parts = root.children.filter { $0.name == "part" }
        guard !parts.isEmpty else { throw ReadError.noNotes }

        var reader = Reader()
        // One part with two staves is a piano; otherwise the first two parts become the two hands.
        let firstStaves = Int(parts[0].first("measure")?.child("attributes")?.child("staves")?.text ?? "1") ?? 1
        if firstStaves >= 2 || parts.count == 1 {
            try reader.read(parts[0], staffFor: { $0 >= 2 ? .lower : .upper }, isMain: true)
        } else {
            try reader.read(parts[0], staffFor: { _ in .upper }, isMain: true)
            try reader.read(parts[1], staffFor: { _ in .lower }, isMain: false)
        }
        // A single staff in bass clef is for the left hand.
        if parts.count == 1, firstStaves == 1, reader.firstClef == "F" {
            reader.notes = reader.notes.map { note in
                Score.Note(pitch: note.pitch, start: note.start, length: note.length, staff: .lower, finger: note.finger,
                           isDotted: note.isDotted, tiedToNext: note.tiedToNext, isTiedFromPrevious: note.isTiedFromPrevious,
                           isStaccato: note.isStaccato, isAccented: note.isAccented, step: note.step, alter: note.alter,
                           tuplet: note.tuplet, ornament: note.ornament)
            }
            reader.graces = reader.graces.map { Score.Grace(pitch: $0.pitch, start: $0.start, staff: .lower, step: $0.step, alter: $0.alter, order: $0.order) }
            reader.tuplets = reader.tuplets.map { Score.Tuplet(staff: .lower, from: $0.from, to: $0.to) }
            reader.marks = reader.marks.map { Score.Mark(start: $0.start, staff: .lower, text: $0.text) }
            reader.slurs = reader.slurs.map { Score.Slur(staff: .lower, from: $0.from, to: $0.to) }
            reader.hairpins = reader.hairpins.map { Score.Hairpin(staff: .lower, from: $0.from, to: $0.to, isCrescendo: $0.isCrescendo) }
            reader.lyrics = [:]
        }
        reader.numberVoices()
        guard reader.notes.contains(where: { $0.pitch != nil }) else { throw ReadError.noNotes }
        let (top, bottom) = reader.meter
        let quarterBeats = Double(top) * 4 / Double(bottom)
        guard quarterBeats * 2 == (quarterBeats * 2).rounded(), quarterBeats >= 1 else { throw ReadError.unsupported("\(top)/\(bottom)") }
        return Score(id: id, title: title, detail: composer, beats: quarterBeats, meter: (top, bottom), key: reader.key,
                     bpm: reader.bpm ?? 80, notes: reader.notes, marks: reader.marks, slurs: reader.slurs,
                     hairpins: reader.hairpins, pedals: reader.pedals, lyrics: reader.lyrics, barLines: reader.barLines,
                     graces: reader.graces, tuplets: reader.tuplets, chords: reader.chords)
    }

    // MARK: Walking the parts

    private struct Reader {
        var notes: [Score.Note] = []
        var marks: [Score.Mark] = []
        var slurs: [Score.Slur] = []
        var hairpins: [Score.Hairpin] = []
        var pedals: [Score.Pedal] = []
        /// Where the sustain pedal went down, while it is down.
        var pedalFrom: Double?
        var lyrics: [Double: String] = [:]
        var graces: [Score.Grace] = []
        /// The `voice` number written for each note, in step with `notes`.
        var writtenVoices: [String] = []
        var tuplets: [Score.Tuplet] = []
        var chords: [Score.ChordSymbol] = []
        /// MusicXML chord kinds Keyra can name, by their suffix.
        private static let chordKinds: [String: String] = [
            "major": "", "minor": "m", "dominant": "7", "major-seventh": "maj7", "minor-seventh": "m7",
            "diminished": "dim", "augmented": "aug", "suspended-fourth": "sus4", "suspended-second": "sus2",
        ]

        /// `<harmony>`: a chord symbol such as C, Am or G7/B. Kinds Keyra has no sound for are left out.
        mutating func readHarmony(_ item: Element, at beat: Double) {
            func name(_ element: Element?, step: String, alter: String) -> String? {
                guard let element, let letter = element.child(step)?.text.trimmingCharacters(in: .whitespacesAndNewlines),
                      letter.count == 1 else { return nil }
                let shift = element.child(alter)?.number ?? 0
                return letter + (shift > 0 ? "#" : shift < 0 ? "b" : "")
            }
            guard let root = name(item.child("root"), step: "root-step", alter: "root-alter"),
                  let suffix = Self.chordKinds[item.child("kind")?.text.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""] else { return }
            var text = root + suffix
            if let bass = name(item.child("bass"), step: "bass-step", alter: "bass-alter") { text += "/" + bass }
            guard let (chord, bass) = Chord.parse(text), !chords.contains(where: { abs($0.start - beat) < 0.001 }) else { return }
            chords.append(Score.ChordSymbol(start: beat, text: text, chord: chord, bass: bass))
        }
        var barLines: [Double] = [0]
        var key = 0
        var meter = (4, 4)
        var bpm: Double?
        var firstClef: String?

        private static let dynamics: Set<String> = ["ppp", "pp", "p", "mp", "mf", "f", "ff", "fff", "sf", "sfz", "fp"]

        /// A staff with two voices gets stems up for the first and down for the others.
        mutating func numberVoices() {
            for staff in [Score.Staff.upper, .lower] {
                let indices = notes.indices.filter { notes[$0].staff == staff }
                var order: [String] = []
                for index in indices where !order.contains(writtenVoices[index]) { order.append(writtenVoices[index]) }
                guard order.count > 1 else { continue }
                for index in indices { notes[index].voice = writtenVoices[index] == order[0] ? 1 : 2 }
            }
        }

        mutating func read(_ part: Element, staffFor: (Int) -> Score.Staff, isMain: Bool) throws {
            var divisions = 1.0
            var measureStart = 0.0
            var bar = 0
            var openSlurs: [String: (Score.Staff, Double)] = [:]
            var openWedges: [Score.Staff: (Double, Bool)] = [:]
            var tiedPitches: [Score.Staff: Set<Int>] = [:]
            /// Grace notes waiting for the next note on their staff.
            var pendingGraces: [Score.Staff: [(pitch: Int, step: Int, alter: Int)]] = [:]
            var openTuplets: [Score.Staff: Double] = [:]
            var sawKey = false, sawTime = false

            for measure in part.children where measure.name == "measure" {
                var time = 0.0
                var longest = 0.0
                var lastStart = 0.0
                for item in measure.children {
                    switch item.name {
                    case "attributes":
                        if let value = item.child("divisions")?.number { divisions = max(value, 1) }
                        if !sawKey, let fifths = item.child("key")?.child("fifths")?.number {
                            if isMain { key = Int(fifths) }
                            sawKey = true
                        }
                        if !sawTime, let time = item.child("time"), let beats = time.child("beats")?.text, let unit = time.child("beat-type")?.number {
                            // "3+2" style beats add up.
                            let total = beats.split(separator: "+").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }.reduce(0, +)
                            if isMain, total > 0 { meter = (total, Int(unit)) }
                            sawTime = true
                        }
                        if firstClef == nil, let sign = item.child("clef")?.child("sign")?.text { firstClef = sign }
                    case "backup":
                        time -= (item.child("duration")?.number ?? 0) / divisions
                    case "forward":
                        time += (item.child("duration")?.number ?? 0) / divisions
                        longest = max(longest, time)
                    case "direction":
                        let at = measureStart + time + (item.child("offset")?.number ?? 0) / divisions
                        let staff = staffFor(Int(item.child("staff")?.number ?? 1))
                        if let tempo = item.child("sound")?.attributes["tempo"].flatMap(Double.init), bpm == nil { bpm = tempo }
                        for kind in item.all("direction-type") {
                            if let dynamic = kind.child("dynamics")?.children.first?.name, Self.dynamics.contains(dynamic) {
                                if let open = openWedges.removeValue(forKey: staff), at > open.0 {
                                    hairpins.append(Score.Hairpin(staff: staff, from: open.0, to: at, isCrescendo: open.1))
                                }
                                marks.append(Score.Mark(start: at, staff: staff, text: dynamic))
                            }
                            if let wedge = kind.child("wedge"), let type = wedge.attributes["type"] {
                                if type == "stop" {
                                    if let open = openWedges.removeValue(forKey: staff), at > open.0 {
                                        hairpins.append(Score.Hairpin(staff: staff, from: open.0, to: at, isCrescendo: open.1))
                                    }
                                } else {
                                    openWedges[staff] = (at, type == "crescendo")
                                }
                            }
                            if let pedal = kind.child("pedal"), let type = pedal.attributes["type"] {
                                // `change` lifts and presses again at once.
                                if ["stop", "change"].contains(type), let from = pedalFrom, at > from {
                                    pedals.append(Score.Pedal(from: from, to: at))
                                    pedalFrom = nil
                                }
                                if ["start", "change"].contains(type) { pedalFrom = at }
                            }
                            if bpm == nil, let metronome = kind.child("metronome"), let perMinute = metronome.child("per-minute")?.number {
                                let unit = metronome.child("beat-unit")?.text ?? "quarter"
                                let dotted = metronome.child("beat-unit-dot") != nil
                                bpm = perMinute * (Self.quarters[unit] ?? 1) * (dotted ? 1.5 : 1)
                            }
                        }
                    case "harmony":
                        readHarmony(item, at: measureStart + time + (item.child("offset")?.number ?? 0) / divisions)
                    case "sound":
                        if bpm == nil, let tempo = item.attributes["tempo"].flatMap(Double.init) { bpm = tempo }
                    case "note":
                        if item.child("cue") != nil { continue }
                        if item.child("grace") != nil {
                            if let written = item.child("pitch"), let letter = written.child("step")?.text, let octave = written.child("octave")?.number,
                               let index = "CDEFGAB".firstIndex(of: Character(letter.uppercased())) {
                                let position = "CDEFGAB".distance(from: "CDEFGAB".startIndex, to: index)
                                let semitone = [0, 2, 4, 5, 7, 9, 11][position]
                                let alter = Int((written.child("alter")?.number ?? 0).rounded())
                                let staff = staffFor(Int(item.child("staff")?.number ?? 1))
                                pendingGraces[staff, default: []].append(((Int(octave) + 1) * 12 + semitone + alter, (Int(octave) + 1) * 7 + position, alter))
                            }
                            continue
                        }
                        let length = (item.child("duration")?.number ?? 0) / divisions
                        let isChord = item.child("chord") != nil
                        let start = isChord ? lastStart : time
                        let staff = staffFor(Int(item.child("staff")?.number ?? 1))
                        let notations = item.all("notations")
                        var pitch: Int?, step: Int?, alter = 0
                        if let written = item.child("pitch"), let letter = written.child("step")?.text, let octave = written.child("octave")?.number {
                            let letters: [String: (Int, Int)] = ["C": (0, 0), "D": (1, 2), "E": (2, 4), "F": (3, 5), "G": (4, 7), "A": (5, 9), "B": (6, 11)]
                            guard let (index, semitone) = letters[letter.uppercased()] else { throw ReadError.unsupported("step \(letter)") }
                            alter = Int((written.child("alter")?.number ?? 0).rounded())
                            pitch = (Int(octave) + 1) * 12 + semitone + alter
                            step = (Int(octave) + 1) * 7 + index
                        }
                        let ties = item.all("tie").compactMap { $0.attributes["type"] }
                            + notations.flatMap { $0.all("tied") }.compactMap { $0.attributes["type"] }
                        let finger = notations.lazy.compactMap { $0.child("technical")?.child("fingering")?.number }.first.map { Int($0) }
                        let isStaccato = notations.contains { $0.child("articulations")?.children.contains { ["staccato", "staccatissimo"].contains($0.name) } == true }
                        let isAccented = notations.contains { $0.child("articulations")?.children.contains { ["accent", "strong-accent"].contains($0.name) } == true }
                        let isDotted = item.child("dot") != nil
                        let beginning = measureStart + start
                        let ornaments = notations.compactMap { $0.child("ornaments") }.flatMap(\.children).map(\.name)
                        let ornament: Score.Ornament? = ornaments.contains("trill-mark") ? .trill
                            : ornaments.contains { ["mordent", "inverted-mordent"].contains($0) } ? .mordent : nil
                        let modification = item.child("time-modification")
                        let isTriplet = modification?.child("actual-notes")?.number == 3 && modification?.child("normal-notes")?.number == 2
                        for tuplet in notations.flatMap({ $0.all("tuplet") }) {
                            if tuplet.attributes["type"] == "start" { openTuplets[staff] = beginning }
                            if tuplet.attributes["type"] == "stop", let from = openTuplets.removeValue(forKey: staff) {
                                tuplets.append(Score.Tuplet(staff: staff, from: from, to: beginning + length))
                            }
                        }
                        if pitch != nil, !isChord, let waiting = pendingGraces.removeValue(forKey: staff) {
                            for (order, grace) in waiting.enumerated() {
                                graces.append(Score.Grace(pitch: grace.pitch, start: beginning, staff: staff, step: grace.step, alter: grace.alter, order: order))
                            }
                        }
                        var isTiedFromPrevious = false
                        if let pitch { isTiedFromPrevious = ties.contains("stop") && tiedPitches[staff, default: []].contains(pitch) }
                        notes.append(Score.Note(pitch: pitch, start: beginning, length: length, staff: staff,
                                                finger: finger.flatMap { (1...5).contains($0) ? $0 : nil }, isDotted: isDotted,
                                                tiedToNext: ties.contains("start"), isTiedFromPrevious: isTiedFromPrevious,
                                                isStaccato: isStaccato, isAccented: isAccented, step: step, alter: pitch == nil ? nil : alter,
                                                tuplet: isTriplet ? 3 : nil, ornament: ornament))
                        writtenVoices.append(item.child("voice")?.text.trimmingCharacters(in: .whitespacesAndNewlines) ?? "1")
                        if let pitch {
                            if ties.contains("start") { tiedPitches[staff, default: []].insert(pitch) } else if ties.contains("stop") {
                                tiedPitches[staff, default: []].remove(pitch)
                            }
                        }
                        for slur in notations.flatMap({ $0.all("slur") }) {
                            let number = slur.attributes["number"] ?? "1"
                            if slur.attributes["type"] == "start" {
                                openSlurs[number] = (staff, beginning)
                            } else if slur.attributes["type"] == "stop", let open = openSlurs.removeValue(forKey: number) {
                                slurs.append(Score.Slur(staff: open.0, from: open.1, to: beginning))
                            }
                        }
                        if staff == .upper, pitch != nil, !isTiedFromPrevious, lyrics[beginning] == nil,
                           let lyric = item.all("lyric").first(where: { ($0.attributes["number"] ?? "1") == "1" }) ?? item.all("lyric").first,
                           let text = lyric.child("text")?.text {
                            let joins = ["begin", "middle"].contains(lyric.child("syllabic")?.text ?? "")
                            lyrics[beginning] = text + (joins ? "-" : "")
                        }
                        if !isChord {
                            lastStart = time
                            time += length
                        }
                        longest = max(longest, time)
                    default:
                        break
                    }
                }
                // A short first bar is an upbeat; otherwise each bar is as long as its longest voice.
                let fullBar = Double(meter.0) * 4 / Double(meter.1)
                let measureLength = longest > 0 ? longest : fullBar
                measureStart += measureLength
                if isMain {
                    barLines.append(measureStart)
                } else if bar + 1 < barLines.count, abs(barLines[bar + 1] - measureStart) > 0.001 {
                    throw ReadError.unsupported("parts with different bar lengths")
                }
                bar += 1
            }
            for (staff, open) in openWedges where measureStart > open.0 {
                hairpins.append(Score.Hairpin(staff: staff, from: open.0, to: measureStart, isCrescendo: open.1))
            }
            if let from = pedalFrom, measureStart > from {
                pedals.append(Score.Pedal(from: from, to: measureStart))
                pedalFrom = nil
            }
        }

        private static let quarters: [String: Double] = ["whole": 4, "half": 2, "quarter": 1, "eighth": 0.5, "16th": 0.25]
    }

    // MARK: A small XML tree

    final class Element {
        let name: String
        let attributes: [String: String]
        var children: [Element] = []
        var text = ""

        init(name: String, attributes: [String: String]) {
            self.name = name
            self.attributes = attributes
        }

        func child(_ name: String) -> Element? { children.first { $0.name == name } }
        func all(_ name: String) -> [Element] { children.filter { $0.name == name } }
        func first(_ name: String) -> Element? { child(name) }
        var number: Double? { Double(text.trimmingCharacters(in: .whitespacesAndNewlines)) }

        static func parse(_ data: Data) -> Element? {
            let builder = Builder()
            let parser = XMLParser(data: data)
            parser.delegate = builder
            // Score files often name a DTD on the web; never fetch it.
            parser.shouldResolveExternalEntities = false
            guard parser.parse() else { return nil }
            return builder.root
        }
    }

    private final class Builder: NSObject, XMLParserDelegate {
        var root: Element?
        private var stack: [Element] = []

        func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?,
                    attributes: [String: String] = [:]) {
            let element = Element(name: name, attributes: attributes)
            stack.last?.children.append(element)
            if root == nil { root = element }
            stack.append(element)
        }

        func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
            if let element = stack.popLast() { element.text = element.text.trimmingCharacters(in: .whitespacesAndNewlines) }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            stack.last?.text += string
        }
    }
}

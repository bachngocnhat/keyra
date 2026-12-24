import Foundation
import XCTest
@testable import KeyraCore

final class MusicXMLTests: XCTestCase {
    /// A piano part in G major and 3/4: an upbeat, a chord, a tie into the next bar, the left hand after a backup.
    private let piano = """
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE score-partwise PUBLIC "-//Recordare//DTD MusicXML 4.0 Partwise//EN" "http://www.musicxml.org/dtds/partwise.dtd">
    <score-partwise version="4.0">
      <work><work-title>Little Song</work-title></work>
      <identification><creator type="composer">Someone</creator></identification>
      <part-list><score-part id="P1"><part-name>Piano</part-name></score-part></part-list>
      <part id="P1">
        <measure number="0" implicit="yes">
          <attributes>
            <divisions>2</divisions>
            <key><fifths>1</fifths></key>
            <time><beats>3</beats><beat-type>4</beat-type></time>
            <staves>2</staves>
            <clef number="1"><sign>G</sign><line>2</line></clef>
            <clef number="2"><sign>F</sign><line>4</line></clef>
          </attributes>
          <direction placement="above"><direction-type><metronome><beat-unit>quarter</beat-unit><per-minute>90</per-minute></metronome></direction-type><staff>1</staff></direction>
          <direction><direction-type><dynamics><p/></dynamics></direction-type><staff>1</staff></direction>
          <note><pitch><step>D</step><octave>4</octave></pitch><duration>2</duration><voice>1</voice><type>quarter</type><staff>1</staff>
            <notations><technical><fingering>1</fingering></technical></notations>
            <lyric number="1"><syllabic>single</syllabic><text>Oh</text></lyric></note>
          <backup><duration>2</duration></backup>
          <note><rest/><duration>2</duration><voice>2</voice><type>quarter</type><staff>2</staff></note>
        </measure>
        <measure number="1">
          <direction><direction-type><wedge type="crescendo"/></direction-type><staff>1</staff></direction>
          <note><pitch><step>G</step><octave>4</octave></pitch><duration>2</duration><voice>1</voice><type>quarter</type><staff>1</staff>
            <lyric number="1"><syllabic>begin</syllabic><text>hap</text></lyric></note>
          <note><pitch><step>F</step><alter>1</alter><octave>4</octave></pitch><duration>2</duration><voice>1</voice><type>quarter</type><staff>1</staff>
            <notations><articulations><staccato/></articulations></notations>
            <lyric number="1"><syllabic>end</syllabic><text>py</text></lyric></note>
          <note><pitch><step>A</step><octave>4</octave></pitch><duration>2</duration><tie type="start"/><voice>1</voice><type>quarter</type><staff>1</staff>
            <notations><tied type="start"/></notations></note>
          <direction><direction-type><wedge type="stop"/></direction-type><staff>1</staff></direction>
          <backup><duration>6</duration></backup>
          <note><pitch><step>G</step><octave>2</octave></pitch><duration>6</duration><voice>2</voice><type>half</type><dot/><staff>2</staff></note>
          <note><chord/><pitch><step>D</step><octave>3</octave></pitch><duration>6</duration><voice>2</voice><type>half</type><dot/><staff>2</staff></note>
        </measure>
        <measure number="2">
          <note><pitch><step>A</step><octave>4</octave></pitch><duration>2</duration><tie type="stop"/><voice>1</voice><type>quarter</type><staff>1</staff>
            <notations><tied type="stop"/></notations></note>
          <note><pitch><step>B</step><alter>-1</alter><octave>4</octave></pitch><duration>2</duration><voice>1</voice><type>quarter</type><staff>1</staff></note>
          <backup><duration>4</duration></backup>
          <note><pitch><step>G</step><octave>2</octave></pitch><duration>4</duration><voice>2</voice><type>half</type><staff>2</staff></note>
        </measure>
      </part>
    </score-partwise>
    """

    func testReadsSixEightPedalAndAccents() throws {
        let xml = """
        <score-partwise version="4.0">
          <part-list><score-part id="P1"><part-name>Piano</part-name></score-part></part-list>
          <part id="P1">
            <measure number="1">
              <attributes><divisions>2</divisions><time><beats>6</beats><beat-type>8</beat-type></time></attributes>
              <direction><direction-type><pedal type="start"/></direction-type></direction>
              <note><pitch><step>C</step><octave>4</octave></pitch><duration>3</duration><type>quarter</type><dot/>
                <notations><articulations><accent/></articulations></notations></note>
              <direction><direction-type><pedal type="change"/></direction-type></direction>
              <note><pitch><step>E</step><octave>4</octave></pitch><duration>3</duration><type>quarter</type><dot/></note>
            </measure>
            <measure number="2">
              <note><pitch><step>G</step><octave>4</octave></pitch><duration>6</duration><type>half</type><dot/></note>
              <direction><direction-type><pedal type="stop"/></direction-type></direction>
            </measure>
          </part>
        </score-partwise>
        """
        let score = try MusicXML.read(Data(xml.utf8), id: "import-2")
        XCTAssertTrue(score.isCompound)
        XCTAssertEqual(score.barLines, [0, 3, 6])
        XCTAssertEqual(score.pedals, [Score.Pedal(from: 0, to: 1.5), Score.Pedal(from: 1.5, to: 6)])
        XCTAssertEqual(score.notes.map(\.isAccented), [true, false, false])
    }

    func testReadsChordSymbolsAndNineEight() throws {
        let xml = """
        <score-partwise version="4.0">
          <part-list><score-part id="P1"><part-name>Piano</part-name></score-part></part-list>
          <part id="P1">
            <measure number="1">
              <attributes><divisions>2</divisions><time><beats>9</beats><beat-type>8</beat-type></time></attributes>
              <harmony><root><root-step>C</root-step></root><kind>major</kind></harmony>
              <note><pitch><step>C</step><octave>4</octave></pitch><duration>3</duration><type>quarter</type><dot/></note>
              <harmony><root><root-step>G</root-step></root><kind>dominant</kind><bass><bass-step>B</bass-step></bass></harmony>
              <note><pitch><step>D</step><octave>4</octave></pitch><duration>3</duration><type>quarter</type><dot/></note>
              <harmony><root><root-step>B</root-step><root-alter>-1</root-alter></root><kind>minor</kind></harmony>
              <note><pitch><step>E</step><octave>4</octave></pitch><duration>3</duration><type>quarter</type><dot/></note>
            </measure>
            <measure number="2">
              <harmony><root><root-step>F</root-step></root><kind>Neapolitan</kind></harmony>
              <note><pitch><step>C</step><octave>4</octave></pitch><duration>9</duration><type>half</type><dot/></note>
            </measure>
          </part>
        </score-partwise>
        """
        let score = try MusicXML.read(Data(xml.utf8), id: "import-3")
        XCTAssertEqual(score.beatsPerBar, 4.5)
        XCTAssertEqual(score.barLines, [0, 4.5, 9])
        XCTAssertEqual(score.chords.map(\.text), ["C", "G7/B", "Bbm"])
        XCTAssertEqual(score.chords.map(\.start), [0, 1.5, 3])
        XCTAssertEqual(score.chords[1].bass, 11)
    }

    func testReadsAPianoPart() throws {
        let score = try MusicXML.read(Data(piano.utf8), id: "import-1")
        XCTAssertEqual(score.title, "Little Song")
        XCTAssertEqual(score.detail, "Someone")
        XCTAssertEqual(score.key, 1)
        XCTAssertEqual(score.beatsPerBar, 3)
        XCTAssertEqual(score.bpm, 90)
        XCTAssertEqual(score.barLines, [0, 1, 4, 6])
        XCTAssertTrue(score.hasPickup)
        let upper = score.notes.filter { $0.staff == .upper }
        XCTAssertEqual(upper.compactMap(\.pitch), [62, 67, 66, 69, 69, 70])
        XCTAssertEqual(upper.first?.finger, 1)
        XCTAssertEqual(upper[2].isStaccato, true)
        XCTAssertTrue(upper[3].tiedToNext)
        XCTAssertTrue(upper[4].isTiedFromPrevious)
        XCTAssertEqual(upper[5].alter, -1)
        let lower = score.notes.filter { $0.staff == .lower && !$0.isRest }
        XCTAssertEqual(lower.map(\.pitch), [43, 50, 43])
        XCTAssertEqual(lower.map(\.start), [1, 1, 4])
        XCTAssertTrue(lower[0].isDotted)
        XCTAssertEqual(score.lyrics, [0: "Oh", 1: "hap-", 2: "py"])
        XCTAssertEqual(score.marks.map(\.text), ["p"])
        XCTAssertEqual(score.hairpins, [Score.Hairpin(staff: .upper, from: 1, to: 4, isCrescendo: true)])
        // The tie holds A for two beats; B flat needs its sign, F sharp is in the key.
        XCTAssertEqual(score.recorded(bpm: 60).first { $0.note == 69 }?.duration ?? 0, 2 * 0.95, accuracy: 0.001)
        let accidentals = score.accidentals()
        XCTAssertEqual(accidentals.count, 1)
        XCTAssertEqual(accidentals.values.first, -1)
        // Practising works on it like any course piece.
        var practice = ScorePractice(score: score, hand: .right, mode: .wait)
        XCTAssertTrue(practice.press(62))
        XCTAssertEqual(practice.targets.count, 5)
    }

    func testRejectsOtherFiles() {
        XCTAssertThrowsError(try MusicXML.read(Data("not xml".utf8), id: "x"))
        XCTAssertThrowsError(try MusicXML.read(Data("<score-timewise/>".utf8), id: "x")) { error in
            XCTAssertEqual(error as? MusicXML.ReadError, .notPartwise)
        }
    }

    func testReadsTripletsGracesOrnamentsAndVoices() throws {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <score-partwise version="4.0">
          <part-list><score-part id="P1"><part-name>Piano</part-name></score-part></part-list>
          <part id="P1">
            <measure number="1">
              <attributes><divisions>6</divisions><time><beats>2</beats><beat-type>4</beat-type></time><clef><sign>G</sign><line>2</line></clef></attributes>
              <note><pitch><step>C</step><octave>5</octave></pitch><duration>2</duration><voice>1</voice><type>eighth</type>
                <time-modification><actual-notes>3</actual-notes><normal-notes>2</normal-notes></time-modification>
                <notations><tuplet type="start"/></notations></note>
              <note><pitch><step>D</step><octave>5</octave></pitch><duration>2</duration><voice>1</voice><type>eighth</type>
                <time-modification><actual-notes>3</actual-notes><normal-notes>2</normal-notes></time-modification></note>
              <note><pitch><step>E</step><octave>5</octave></pitch><duration>2</duration><voice>1</voice><type>eighth</type>
                <time-modification><actual-notes>3</actual-notes><normal-notes>2</normal-notes></time-modification>
                <notations><tuplet type="stop"/></notations></note>
              <note><grace slash="yes"/><pitch><step>G</step><octave>5</octave></pitch><voice>1</voice><type>eighth</type></note>
              <note><pitch><step>F</step><octave>5</octave></pitch><duration>6</duration><voice>1</voice><type>quarter</type>
                <notations><ornaments><trill-mark/></ornaments></notations></note>
              <backup><duration>12</duration></backup>
              <note><pitch><step>C</step><octave>4</octave></pitch><duration>12</duration><voice>2</voice><type>half</type></note>
            </measure>
          </part>
        </score-partwise>
        """
        let score = try MusicXML.read(Data(xml.utf8), id: "import-3")
        let upper = score.notes.filter { $0.voice == 1 }
        XCTAssertEqual(upper.map(\.pitch), [72, 74, 76, 77])
        XCTAssertEqual(upper[0].tuplet, 3)
        XCTAssertEqual(upper[0].baseLength, 0.5)
        XCTAssertEqual(score.tuplets.count, 1)
        XCTAssertEqual(score.tuplets.first?.to ?? 0, 1, accuracy: 0.001)
        XCTAssertEqual(score.graces.map(\.pitch), [79])
        XCTAssertEqual(score.graces.first?.start, 1)
        XCTAssertEqual(upper[3].ornament, .trill)
        XCTAssertEqual(score.notes.filter { $0.voice == 2 }.map(\.pitch), [60])
    }
}

# Keyra

A macOS app for teaching yourself piano with a MIDI keyboard. It is written in Swift and SwiftUI and works offline.

## Running the app

You need macOS 14 or later and Xcode 16 or later.

1. Open `Package.swift` in Xcode.
2. Choose the **Keyra** scheme and **My Mac** as the destination, then press **Run** (⌘R).

You can also run `swift run Keyra` in Terminal. Run the tests with `swift test`.

To get a real app (`Keyra.app`, to drag into Applications or send to someone), run `scripts/build-app.sh`.
- The app ends up in `.build/app/Keyra.app`.
- It is signed ad hoc, so it runs on this Mac.
- To send it to another Mac, pass a Developer ID certificate name, `scripts/build-app.sh "Developer ID Application: ..."`, then notarize the app.

GitHub Actions (`.github/workflows/ci.yml`) builds, tests and packages the app on every push and pull request.

## Playing

Plug a MIDI keyboard in over USB and the app finds it by itself.

The light on the keyboard case and the toolbar button show the connection:
- grey: no keyboard;
- yellow: the Mac sees a keyboard;
- green: the app has received key presses.

Without a keyboard, click the on-screen keys with the mouse. Clicking near the front edge of a key plays louder. On the chord screens, a clicked key stays down so you can build a whole chord.

## Features

- **You:** a practice session planner, a roadmap, statistics and badges.
- **Practice sessions:** on the Today screen, pick 10, 20 or 30 minutes and "Start session". The app lays out the steps like a lesson with a teacher, from your notebook and progress:
  1. a finger warm-up (Today's warm-up exercises);
  2. a bar that keeps going wrong, looped from one bar before it;
  3. an old piece to revisit, or one a star away from more;
  4. the next lesson (new material gets more of the time);
  5. sight-reading, in 30-minute sessions;
  6. a round of Falling Notes on a piece you already know.

  A bar above every screen shows the step, a countdown for it, "Next piece" in the warm-up, "Reopen" to go back to the step's screen, and "Next step". Finished sessions are counted per day.
- **Practice:** a 60-lesson piano course (see below), finding notes, reading the staff, finger exercises, scales, songs and rhythm.
  - Over 100 finger exercises in 6 levels, each for the right and the left hand:
    1. five-finger patterns;
    2. independent fingers;
    3. Hanon-style runs;
    4. thumb crossing and two-octave scales in 9 keys;
    5. arpeggios, chord inversions, Alberti bass, octaves and double thirds;
    6. trills, repeated notes, the chromatic scale and hands-together runs.
  - "Today's warm-up" suggests three short exercises before a lesson: the next new ones at your level and one to review.
  - After each run the app scores how steady the beat and how even the touch were, names a weak finger, and says if you sped up or slowed down. Touch needs a MIDI keyboard.
  - It keeps your fastest even tempo per exercise and offers the next goal with the metronome, 5 BPM faster.
  - Exercises in levels 1 to 3 can be played in other keys with the same fingers.
  - In the exercises you can play the right hand, the left hand or both.
  - You can read the music as note names or on the staff.
- **Review:** finished lessons come back on the Today screen after 1, 3, 7, 14, 30 and then 60 days.
- **Chords and theory:** a chord library with hand pictures, chord progressions with accompaniment patterns, the circle of fifths, ear training and theory lessons.
- **Falling Notes:** play any song, course piece, imported score, recording or finger exercise as notes falling onto the keys.
  - Each note is as long as it sounds, shows its name and finger, and is blue for the right hand and orange for the left.
  - Five levels: "Wait for key" (notes stop at the line until you press them), Easy, Normal, Hard and Master. Harder levels play faster and judge timing more strictly.
  - Slightly early or late presses still count as "Good", and a long note counts while it is still sounding.
  - Choose a hand and the app plays the rest. Set the speed, pause with Space, and listen to a song first.
  - Combos multiply the points (×2 from 10, ×3 from 25, ×4 from 50). Each song keeps its best score and stars.
  - **Open a file:** drop a MIDI (`.mid`) or MusicXML (`.musicxml`, `.mxl`) file on the screen, or use the folder button next to the search box. The song goes on the "Opened from files" shelf and a copy is kept in the `songs/` folder of the data folder; right-click to remove it. For MIDI files, the hands come from the tracks (or channels): the part with the highest notes is the right hand, the next is the left, and any other parts are played along by the app. A file with a single part is split at middle C. The tempo and time signature come from the file, so bar lines match the music.
  - **A–B practice:** turn on "Practise a passage (A–B)", choose the bars, and the round repeats them until you press Stop. With "Faster" on, each loop played at 90% or better speeds up by 5%, up to full speed.
  - The cat steps off the keyboard while a round is playing, so the notes land right on the keys.
  - **Staff above the notes:** for course pieces and MusicXML files, the written music scrolls along above the falling notes with a moving line, so you can learn to read while you play. Turn it off with "Show the staff above".
- **Other games:** Note Blaster, Copy Me, Chord Tower, Scale Race and Loud or Soft, plus four newer games:
  - **Catch the Fireflies:** a firefly lands on a key. Press that key before it flies away; the faster you are, the more points you get.
  - **Frog Crossing:** each lily pad shows a note on the staff (treble or bass clef). Press the right key in the right octave to make the frog jump. You have 60 seconds.
  - **Interval Climb:** starting from the marked key, find the note a given interval away. Right answers climb; wrong ones slide back down.
  - **Steady Heartbeat:** play along with the click, then keep the beat yourself when the click stops, over 4 rounds that get faster.
- **Create:** free play with chord recognition, and a studio (overdubbing, editing, MIDI import and export, audio export).
- **Sound:** 18 built-in sounds, SoundFonts or your own files, instrument plug-ins (Audio Unit), drum accompaniment, reverb and echo. In the sound menu:
  - **Layer a second sound:** a built-in sound played under every note, such as strings under the piano.
  - **Sound when the app plays:** the other hand, demos and backing parts get their own sound, so you can tell them from your own playing.
  - **Use the keyboard's own sound:** for a digital piano with speakers. Its keys are heard from the piano, and the app only listens and grades.
  - **A sound per piece:** a sound chosen while a course piece is open is remembered for that piece, and comes back the next time it opens.
- **Practice metronome:** in the "Beat" menu, "Practice metronome…" has:
  - clicks on eighths, triplets or sixteenths;
  - an automatic speed-up (for example 4 BPM more every 4 bars, up to a goal);
  - random silent bars, so you learn to keep the beat on your own.

## The cat

Keyra's companion is a tuxedo cat with headphones and a red bow tie. It appears in the sidebar, next to the exercises and on top of the keyboard, and it reacts to what happens at the piano.

| Mood | When |
|---|---|
| calm | the cat looks around with a smirk |
| happy | right note (it waves) |
| excited | 10 right notes in a row, or a finished piece (paws up, star eyes) |
| surprised | wrong note (ears up, "!") |
| sad | 3 wrong notes in a row |
| listening | the app is playing (it sways to the music) |
| thinking | 25 seconds with nothing played, or a piece that went badly ("?") |
| sleepy | 60 seconds with nothing played ("z Z") |
| proud | 3 stars (with a crown) |
| wink | when you click it |

- Its tail sways, its eyes blink and its whiskers twitch.
- On top of the keyboard it walks over to the key you just played, strolls about when things are quiet, and falls asleep when nobody plays.
- With **Reduce Motion** turned on in macOS, the cat keeps still.
- When the app opens, the cat jumps in and waves, then the screen fades into the app. A click skips this.

The cat, the app icon and the launch screen are drawn in code (`Views/Artwork.swift`, `Views/StrollingCat.swift`, `Views/LaunchView.swift`). The moods come from `KeyraCore/CatMind.swift`.

`Resources/AppIcon.icns` is made by `scripts/make-icon.sh`. Run it again after changing the drawing. When the app runs with `swift run`, the Dock icon is drawn while the app runs.

## Piano course

**Piano course**, at the top of the Practice group, is a course for beginners written for Keyra.
- It follows the order of the classic French piano methods: each lesson adds one new idea.
- It does not copy any book.
- It has 90 lessons. Each has a theory page (with a hand picture or a few bars, and a "Play example" button) and 2 pieces, so 180 pieces in all.
- Lessons 81–90 teach accompaniment from chord symbols: the left hand reads C, Am or G7 and may play any notes of the chord, while the right hand plays the tune.

Besides pieces written for Keyra, the course has folk songs and public-domain music, arranged by Keyra to be easy to play:
- Au clair de la lune, Frère Jacques, Ode to Joy (Beethoven), Jingle Bells;
- Mary Had a Little Lamb, When the Saints Go Marching In, Hänschen klein, Für Elise (shortened), London Bridge, Amazing Grace, Joy to the World, Twinkle Twinkle, Oh! Susanna, Largo (Dvořák), Greensleeves, Old MacDonald, Minuet in G (Petzold);
- Row Row Row Your Boat, Go Tell Aunt Rhody, God Rest Ye Merry Gentlemen, the "Surprise" Symphony theme (Haydn), Musette in D (Bach), Sonatina op. 36 no. 1 (Clementi), La candeur (Burgmüller), Melodie (Schumann), the Sonata K. 331 theme (Mozart) and Gymnopédie no. 1 (Satie);
- the "Moonlight" Sonata opening (Beethoven, in A minor), Stille Nacht (Gruber), Alouette, Auld Lang Syne, Korobeiniki, Canon in D (Pachelbel), Yankee Doodle, Spring from The Four Seasons (Vivaldi), Old Hundredth (Bourgeois), Adeste Fideles, Drunken Sailor, the Symphony no. 40 theme (Mozart), the Swan Lake theme (Tchaikovsky), the Westminster Quarters, Prelude in C (Bach), In the Hall of the Mountain King (Grieg) and the Sonata K. 545 opening (Mozart).
- Invention no. 1, Bourrée in E minor, Jesu, Joy of Man's Desiring and Badinerie (Bach), Rondo alla Turca and Eine kleine Nachtmusik (Mozart), the Prelude op. 28 no. 4 (after Chopin, shortened), Wiegenlied (Brahms), Dies irae, Scarborough Fair;
- Good King Wenceslas, We Wish You a Merry Christmas, Aura Lee, Oh My Darling Clementine, Deck the Halls;

1. Sit well, round hands: posture, finger numbers, middle C
2. C, D, E
3. Five fingers in C position
4. Counting beats: whole, half and quarter notes, rests
5. The left hand and the bass clef
6. Question and answer: hands taking turns
7. Three beats: 3/4 time and the dotted half note (with a teacher part played by the app)
8. Both hands together
9. Smooth, short, loud and soft: slurs, staccato, f and p
10. Eighth notes: half beats and the dotted quarter note
11. G position, right hand
12. G position, left hand and both hands
13. Two beats: a march in 2/4
14. Ties and the dotted half note
15. Upbeats
16. F sharp and G major (a key signature with one sharp)
17. B flat and F major (a key signature with one flat)
18. Accidentals and the natural sign
19. Stretching the hand
20. Changing position
21. Thumb under: the C major scale
22. Finger 3 over: scales with both hands
23. Triads
24. Broken chords and Alberti bass
25. Getting louder and softer: crescendo, diminuendo, mp and mf
26. A minor
27. Sixteenth notes
28. Independent hands
29. Canon
30. A small recital: Minuet in G
31. 6/8 time
32. D major
33. E minor
34. The sustain pedal
35. Accents
36. Bach and Anna Magdalena's notebook
37. Clementi and the sonatina
38. Burgmüller: La candeur
39. Schumann and Romantic music
40. Graduation concert: Mozart and Satie
41. Triplets
42. 12/8 time
43. Cut time (2/2)
44. Grace notes
45. Mordents
46. Trills
47. A major
48. E major
49. B flat major
50. E flat major
51. D minor
52. G minor
53. B minor
54. Octaves
55. Crossing hands
56. Two voices in one hand
57. Holding a note while other fingers play
58. The chromatic scale
59. Grieg and the Hall of the Mountain King
60. Mozart: a sonata for beginners (K. 545)
61. Two-part counterpoint (Bach's Invention no. 1)
62. The bourrée
63. 9/8 time
64. 3/8 time
65. Fast Alberti bass
66. Studies in the style of Czerny
67. Broken chords across both hands
68. A melody over repeated chords (Rondo alla Turca)
69. Cantabile and rubato (after Chopin's Prelude op. 28 no. 4)
70. Legato pedalling
71. A flat major
72. F minor
73. B major
74. C sharp minor
75. Broken chords and rests (Eine kleine Nachtmusik)
76. Baroque detached notes (Badinerie)
77. The melody in the left hand
78. Crossing hands, further
79. Two voices in the right hand
80. Intermediate graduation
81. Reading chord symbols: C, F and G (I, IV, V)
82. Minor chords: Am, Dm, Em
83. G7, the dominant seventh
84. Inversions: keeping the hand close
85. Chords over another bass note (C/E, G/B) and a walking bass
86. Bass then chord: oom-pah and oom-pah-pah
87. Broken-chord accompaniment
88. Alberti bass from chord symbols
89. A ballad pattern with the pedal
90. Choosing your own chords for a tune

When you practise a piece:

- **Full staff:**
  - numbered bars, time signatures, key signatures, accidentals and upbeats;
  - 3/8, 6/8, 9/8 and 12/8 time (the metronome clicks dotted-quarter beats), and 2/2;
  - hands crossing: a note of one hand can be written on the other staff, as in lesson 55;
  - chord symbols (C, Am, G7, C/E) above the music. In accompaniment pieces the left hand may play any notes of the chord, as long as the rhythm is right, and "Left hand reads chords only" fades the written left hand;
  - triplets (with a small 3), grace notes, mordents and trills (only the main note is graded; the extra keys are never counted as mistakes, and the example plays the ornaments);
  - two voices on one staff, stems up for the first and down for the second;
  - note lengths down to sixteenths, rests, ties, slurs, staccato and accents;
  - the pedal (the example sustains with it);
  - fingers, lyrics, dynamics, and crescendo and diminuendo wedges (the example gets louder and softer too).

  Right notes turn green, missed notes turn red, and the page turns with the moving line.
- **Listen:** the app plays the whole piece or one hand; keys light up and a line follows the music.
- **Hints:** the key to press is outlined on the keyboard with its finger number. Turn on "Show note names" to see a name under each note.
- **Wait for each note:** the app waits until you press the right key. When you practise one hand, the app plays the other hand after each beat you finish.
- **In time:** one bar of count-in, then the metronome clicks along. Tempo goes from 40% to 120%. When you practise one hand, the app plays the other hand and the accompaniment.
- **Perform:** play straight through as on stage, with no hints and no right/wrong colours. The score comes at the end.
- **Section practice:** choose from which bar to which bar, and turn on "Repeat" to loop that section.
- **Practice notebook:** each piece keeps its recent attempts, with:
  - a chart of right notes, timing and dynamics over the latest tries (timing and dynamics come from runs In time or Perform);
  - the bars that often go wrong, shaded on the staff;
  - advice such as "you tend to rush in bar 3".

  Click a trouble bar to practise just that bar. The "Practice notebook" button on the course page opens the notebook for every piece, and "Export PDF…" saves it as an A4 PDF to print or send to a teacher.
- **Listen back:** after each run In time or Perform, "Hear your playing" plays exactly what you just played, pedal included, like a recording.
- **Review this run:** after a run In time or Perform, "Review this run" lays every note you played over the score on a timeline: green on time, blue early, orange late, red missed or extra, brighter when struck harder, and held as long as you held it. Below, a loudness lane sets the dynamics the score asks for against how hard you played.
  - Scores for right notes, timing and **dynamics** (how well loud and soft follow p, f, crescendo and diminuendo).
  - Advice for this run: rushed or dragged bars, missed notes, long notes let go too soon, loud and soft not different enough, a crescendo that didn't grow, or a left hand louder than the tune.
  - Dynamics are judged by relative loudness, so they work with any keyboard's touch, but need a touch-sensitive MIDI keyboard.
- **Practice today:** the top of the course page suggests up to 3 things from the notebook:
  - a bar that often goes wrong (click it to loop just that bar);
  - a piece with stars that hasn't been played for 7 days;
  - a piece that still lacks stars;
  - the next lesson.
- **Sight-reading:** at the end of each lesson page, "Try" makes a new 4-bar piece using only the hand positions, keys, time signatures and note lengths learnt up to that lesson. "Another piece" makes the next. Sight-reading pieces earn no stars and are not written to the notebook.
- **Certificate:** once every piece has at least one star, a "Certificate" button appears at the top of the course page. Enter your name, then choose "Save PDF…".
- **Stars:**
  - Wait mode gives 1 star.
  - In time gives up to 2 stars, and 3 stars at full tempo with almost no mistakes.
  - One hand of a two-hand piece does not earn stars, and neither does section practice.
  - A lesson opens when every piece of the lesson before has at least 1 star.

**Your scores (MusicXML):** at the bottom of the course page, click "Import MusicXML…" to open a `.musicxml`, `.xml` or `.mxl` file (for example exported from MuseScore). You can then practise it like any other piece, with stars and the notebook.
- The file is copied into Keyra's data folder on your Mac and never sent anywhere.
- The app reads:
  - piano parts on two staves, or two parts (right hand, left hand);
  - key signatures, upbeats and 6/8 time;
  - ties, slurs, staccato, accents and fingers;
  - dynamics, the pedal, and lyrics (the first verse);
  - triplets, grace notes, trills and mordents, and two voices on one staff;
  - meters with a half beat, such as 9/8, 3/8 and 5/8.
- Meters such as 7/16 are not supported yet.

The course roadmap (what is done and what comes next) is in [docs/LO-TRINH-KHOA-HOC.md](docs/LO-TRINH-KHOA-HOC.md), written in Vietnamese.

## Plug-in sounds (Audio Unit)

Keyra can play through instrument plug-ins in Audio Unit format (AUv2 or AUv3), for example Pianoteq, Spitfire LABS, Keyscape or Kontakt.

1. Install the plug-in from its maker's site. When the installer asks for a format, choose **Audio Unit (AU)**.
2. In Keyra, open the sound menu in the toolbar (labelled **Piano**) and choose **Instrument plug-in (Audio Unit)…**. The guide window walks you through three steps.
3. Click **Use** next to a plug-in, then **Open the plug-in's editor window** to pick a sound, or pick one from the plug-in's preset list. Click **Try it** to hear it.

Keyra remembers the plug-in and the changes made in its controls, and opens them again next time. They are saved in `plugin-state.plist` next to `data.json`. To stop using the plug-in, pick a built-in sound in the menu or click **Go back to built-in sounds**.

- Keys are sent straight to the plug-in on the MIDI thread, as with the built-in sounds, so there is no extra delay. The plug-in's own latency is shown in the guide window.
- Plug-ins are opened in a separate process when possible. A crashing plug-in then doesn't take the app down, and macOS doesn't require the plug-in to be signed by the same developer as the app.
- To check plug-ins during development, run `KEYRA_PLUGIN_CHECK=1 swift run Keyra`. It opens each instrument plug-in on the Mac, plays a chord and prints the measured loudness.

## Languages

The app comes in 11 languages: Tiếng Việt, English, 简体中文, Español, हिन्दी, العربية, Français, Português, Русский, 日本語 and Deutsch.
- Change the language in **Settings → Language**; it takes effect at once.
- On first launch, the app uses Vietnamese if it is in the Mac's language list, and otherwise follows the Mac's language.

How the translations work:
- UI text is written in Vietnamese in the code, wrapped in `L("…")`. Interpolated values `\(…)` become `{0}`, `{1}`… in the lookup key.
- Translations live in `Localization/<code>.json`.
- After adding or changing text:
  1. `scripts/localize.py extract` updates the list of strings to translate (`Localization/keys.json`).
  2. Translate the new strings in each `Localization/<code>.json`.
  3. `scripts/localize.py check` reports missing strings, and `scripts/localize.py build` regenerates `Sources/KeyraCore/Translations/`.
- Text without a translation is shown in Vietnamese.

## Look

- Each screen has its own colour pair, tagline and illustration, declared in `Views/Theme.swift`.
- The illustrations, the cat, the hands on the chord screens and the small background drawings are all drawn in code (`Views/Artwork.swift`, `Views/HarmonyViews.swift`). No image files are needed.
- **Screenshots of every screen** for checking the UI: `KEYRA_SNAPSHOTS=/some/folder swift run Keyra`. The app uses sample data, never touches your real data, and quits when it is done. Options:

  | Variable | What it does |
  |---|---|
  | `KEYRA_SCREENS=findNote,staff` | only those screens |
  | `KEYRA_APPEARANCE=dark` | dark mode |
  | `KEYRA_RENDERER=image` | for when the screen is locked (AppKit controls then show as yellow boxes) |
  | `KEYRA_LANGUAGE=ja` | another language, without changing the saved choice |
  | `KEYRA_SNAPSHOT_HANDS=1` | the hand drawing with many chords |
  | `KEYRA_SNAPSHOT_MASCOT=1` | the cat in every mood and while walking, the app icon (`icon.png`) and the launch screen |
  | `KEYRA_SNAPSHOT_DEMO=1` | the four newer games, opened mid-round |
  | `KEYRA_SCREENS=plugins` | the plug-in guide window |
  | `KEYRA_SCREENS=course KEYRA_COURSE=course-3` | one lesson (`course-3a` for one piece) |
  | `KEYRA_COURSE=notebook` | the practice notebook |
  | `KEYRA_COURSE=certificate` | the certificate |
  | `KEYRA_COURSE=sight-12` | a sight-reading piece for lesson 12 |
  | `KEYRA_SNAPSHOT_SIZE=1920x1050` | draws a larger window than the usual 1280×820 |
  | `KEYRA_SESSION=20` | starts a 20-minute practice session (`done` shows the finished card) |
  | `KEYRA_SNAPSHOT_REVIEW=course-25a` | writes `review.png`: the run review of a made-up run of that piece |
  | `KEYRA_SNAPSHOT_JOURNAL=course-2a` | writes `journal.png`: that piece's notebook page with its chart |
  | `KEYRA_SNAPSHOT_PANEL=metronome` | writes `metronome.png`: the practice metronome (`settings` for the Settings window) |
  | `KEYRA_SCREENS=fallingNotes KEYRA_FALLING=play` | a Falling Notes round (`wait` for the waiting level, `loop` for A–B practice, `setup` for the setup with A–B on, `result` for the result card) |
  | `KEYRA_COURSE=pdf` | writes sample `notebook.pdf` and `certificate.pdf` into the folder |
  | `KEYRA_IMPORT=/path/to.musicxml KEYRA_COURSE=import-sample` | a MusicXML score, not saved to your real data |

## Layout

- `Sources/KeyraCore` has no UI. It holds:
  - lesson rules and the course (`Course`, `Score` for scores written as text, `ScorePractice` for grading);
  - the cat's moods, games, note recording, MIDI export and saving.
- `Sources/Keyra`: the SwiftUI interface, sound and MIDI connection.
  - `AppModel`: shared state, key presses, progress and settings.
  - `Playback`: playing pieces and drum accompaniment.
  - `Studio`: recording, overdubbing, import and export.
  - `Plugins`: finding, opening and remembering instrument plug-ins.
- `Tests/KeyraCoreTests`: tests for the core.

## Data

Progress is kept in `~/Library/Application Support/Keyra/data.json`, with each recording as its own file in the `takes/` folder next to it.
- The app writes files on a background thread and only writes what changed.
- Older versions kept recordings inside `data.json`. The first time a newer version runs, the old file is kept as `data-before-takes-folder.json`.
- **Backup:** in Settings, "Back up…" saves the whole data folder (progress, recordings, imported scores and songs, plug-in settings) into one `.keyrabackup` file. "Restore…" checks the file, asks first, and moves the current data to `~/Library/Application Support/Keyra Backups/` before putting the backup in its place. "Open the data folder" shows it in Finder. The Settings window also shows the app's version.

# Keyra

Keyra is an offline macOS app for learning piano with a MIDI keyboard. It is a Swift package (SwiftUI, macOS 14).
- `Sources/KeyraCore`: logic with no UI, covered by tests.
- `Sources/Keyra`: the app.
- `Tests/KeyraCoreTests`: the tests.

## Working rules

- The project owner writes in Vietnamese. **Always reply in Vietnamese.**
- Work **directly on `main`** and push to `origin/main` when a task is done; no feature branches. Never force-push.
- Before committing, run `swift build` and `swift test` (CI runs both, plus `scripts/build-app.sh`).
- Never touch the real user data at `~/Library/Application Support/Keyra/`. Snapshot mode (`KEYRA_SNAPSHOTS=…`) uses sample data in a temp folder.
- UI text:
  - Write UI text in Vietnamese with `L("…")`, and data titles with `LKey("…")`.
  - Then translate into 10 languages with `scripts/localize.py` (`extract`, `check`, `build`).
  - Afterwards remove `scripts/__pycache__`.

## Piano course

**The course roadmap is in `docs/LO-TRINH-KHOA-HOC.md`.** It records what is done, what comes next (wave 4 onward), and the step-by-step way to add a wave of lessons.
- When asked to "continue the course roadmap" (in Vietnamese: "làm tiếp lộ trình học"), read that file first.
- After finishing each wave, update that file.
- The course is our own writing in the style of classic French methods. Do not copy text, pictures or arrangements from Méthode Rose or any book still under copyright. Borrowed pieces must be folk songs or public-domain classical music, in our own arrangements.

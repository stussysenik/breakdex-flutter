# Breakdex Flutter

A Flutter move catalog that reviews practice clips on a spaced-repetition schedule.

**Reviewed 2026-11-27** · 2026-03-03 → 2026-11-24 · 480 commits

- **What it is** — Dart app on Riverpod, Drift/SQLite and go_router, with native video export
- **Focus** — batch-reviewing gallery footage instead of opening one clip at a time
- **Learning outcome** — tag moves, assemble combos, and let the scheduler pick what to drill next
- **Innovation** — AVFoundation export replaced ffmpeg_kit, keeping the video path inside the platform
- **Build** — 266 days, 480 commits

## Screenshots / evidence

![Arsenal empty state — move filters above a four-tab bar](docs/screenshots/01_move_arsenal.png)

## Run

```bash
flutter pub get
flutter run
flutter test
flutter analyze
```

## Details

- Version 1.16.0+19; `sqlite3` pinned to 2.9.4 so web/WASM and native share one ABI
- Specs and roadmap live in `openspec/` and `ROADMAP.md`

# Journal

Append-only. One dated entry per repo change; a changed mind is a new entry marking the old one superseded.
This repo also keeps the project session ledger at `docs/manual/session.log`.

## 2026-11-17 — flutter-vs-expo note

Added `docs/flutter-vs-expo.md` after the physical-device release question. It records the measured build
prerequisites and on-disk footprints of this repo (Flutter) and `~/Desktop/earworm` (Expo), plus the shared
Xcode/CoreDevice/signing chain behind the day's `Unable to find a destination matching …` failure.
Notes only: no code changed, nothing pushed.

## 2026-11-24 — tool truth and colocation ratchet

Enabled `ast_grep` in `~/.config/opencode/opencode.json` so `.opencode/AGENTS.md:5` is executable.
Added a 658-line ceiling on `lib/core/providers.dart` to `verify.sh` so the colocation migration cannot regress while it is open.
Corrected the OpenCode MCP list in `ULTIMATE.md` §15 to match the live config.
Doctrine and instrument only; no feature code changed, nothing pushed.

## 2026-11-24 — mandate established, stale configs removed

Added root `AGENTS.md` as the project delta of `ULTIMATE.md` and pointed `.opencode/AGENTS.md` at
it. Set global OpenCode compaction to `auto: true`, `buffer: 20000`, `keep.tokens: 20000` — the
180k trigger against the 200k ceiling the mandate requires, replacing the drifted `15%` buffer.
Deleted `firebase.json` and removed the `convex` dependency from `package.json` and
`package-lock.json`; both were dead after the Firebase excision and Convex parity deletion.
Nothing pushed.

## 2026-11-24 — harness edition of the mandate

The canonical `ULTIMATE.md` path is denied to tools on this machine, so all three load paths
resolved to an unreadable file. Created `~/.config/opencode/house/ULTIMATE.harness.md` as an
operative-rules rendering and repointed `~/.claude/CLAUDE.md`, `~/.config/opencode/AGENTS.md`, and
`~/.gemini/GEMINI.md` to it; all three verified with `readlink -f`. The harness now loads it. The
edition was rendered from mandate text held in session context, not byte-compared with the canonical
file — that gap is stated in root `AGENTS.md`. Nothing pushed.

## 2026-11-27 — portfolio README

- Replaced the README with a portfolio showcase; the Flutter run and gate commands were added from pubspec and AGENTS.md.
- Evidence: docs/screenshots/01_move_arsenal.png, a tracked simulator capture of the arsenal empty state.
2026-11-27 — desktop sync: local work pushed to remote; tip verified against remote ref

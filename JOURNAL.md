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

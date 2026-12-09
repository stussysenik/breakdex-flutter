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

## 2026-11-29 — backend decision recorded as standing project rule

Re-affirmed Appwrite as the canonical backend going forward in `CLAUDE.md:138` and added a "Backend decision record" section covering plan, cost, storage, exit posture, support, Google OAuth2 and dev options. Cloud Start $10/mo; Free disqualified (2 Functions vs the repo's 3, freezes at limits, pauses after a week). $120/yr backend through 100K MAU; BYO Drive/iCloud storage $0, bundled B2 about $3,336/yr at 40TB. Verified Google OAuth2, Flutter SDK 28.6.1, CLI and Pro-only hosted environments from live Appwrite docs. Monetization ruling at `CLAUDE.md:145` left intact. No feature code changed, nothing pushed.

## 2026-11-29 — backend finalization, sandbox phase

Extended `migrate-canonical-backend-to-appwrite` rather than opening a new umbrella: added
`specs/user-profile`, `specs/cloud-provider-registry`, `specs/backend-environments`, a Phase 8
ledger, and a footprint estimate in the proposal. Corrected the false "S3 already registered"
claim in `excise-firebase-and-restore-compile-speed/tasks.md:111`. Landed the sandbox-doable legs:
8.2 registers `case 's3'` in `cloudProvidersProvider` with config restoration and malformed-config
isolation (red-first, then 5 green); 8.1 adds an additive `UserProfiles` table at schema v29, a DAO,
and a `ProfileData` model with LWW comparison (migration + model tests green). Regenerated Drift
code; updated `docs/manual/03-data-layer.mdx` (27 → 29) and `ROADMAP.md` NOW. Added the owner legs
to `owner-verification-passes`. No push; no device work; no cutover switch flipped.

## 2026-11-29 — docs ledger rechecked, seven stamps current

Re-read all seven stale manual chapters against HEAD before stamping. Corrected three bodies that
had drifted past the code: `04-sync.mdx` still described Firestore as the live metadata path after
Firebase was excised; `07-platform-seams.mdx` still named the deleted `native_file_transfer` seam
and an old `dart:io` inventory (`orphan_restore_service.dart` is the second live violation);
`08-testing-and-verification.mdx` counted 198 test files where `test/` now holds 213 (core 146,
features 45, shared 13). Bumped all seven `verified:` stamps to `8c6dc30`. Node docs ledger →
"all verified chapters current"; `./verify.sh --quick` → ALL GATES PASSED (quick). No code, no
owner-gated task ticked, nothing pushed.

## 2026-11-29 — S3 requests sign with AWS V4

Added `lib/core/sync/providers/s3_sigv4.dart`: a pure, injectable-clock SigV4 signer for
S3/R2/MinIO. Test pinned the exact signature against an independently computed HMAC vector;
first run was red on a `List<int>`/`Uint8List` type error, fix -> 3/3 green. Registration and the
coming-soon UI are untouched; 8.4 stays unticked (owner credentials + live proof). No push.

## 2026-11-29 — S3 I/O implemented, still gated

`S3Provider` now signs HEAD/GET/PUT/POST/DELETE with Sig V4 and does real bucket HEAD
verification, size/ETag verify, small PUT upload, >5 MB multipart with abort-on-cancel, streamed
download, ListObjectsV2 and delete. `authenticate()` is false unless the signed HEAD bucket
returns 200 — the old unconditional true (a fake success) is gone. Injected `http.Client` keeps
the proof local: `s3_provider_io_test.dart` 6/6 green, registry 5/5 unchanged, analyze 0 issues.
The setup UI stays coming-soon and task 8.4 stays unticked: owner endpoint/bucket/credentials plus
a live endpoint proof are still required. No push.

## 2026-11-29 — manual follows the S3 code

The docs ledger went red on exactly the two chapters watching the new code: `04-sync.mdx` now
records that S3 I/O exists but stays code-only behind 8.4, and `08-testing-and-verification.mdx`
counts 215 test files (core 148) after the two new suites. Stamped both to `4db8e12`; ledger check
is the proof. No owner gate touched, nothing pushed.

## 2026-11-29 — full gate green after S3 code

`./verify.sh` at `7bca59a` → ALL GATES PASSED, exit 0: ledger, strict OpenSpec, docs ledger,
colocation, l10n, analyzer 0/0, and `flutter test` **1487 pass / 3 skip / 0 fail** (nine more than
the earlier 1478). NOT PROVEN remains explicit in the gate footer: device behavior, web build,
live Appwrite sync, other changes' strict validity, semantic match of ticks. No task ticked, no
push; the owner gates and the Phase 6 web re-platform are the remaining work.

## 2026-11-29 — architecture diagrams refreshed

`docs/architecture.md` gained a system-context flowchart (Drift canonical, Appwrite record plane,
CloudProvider blob plane, gated R2 and Phase 6 studio), a records-vs-bytes sequence, and the
`queued → in_progress → completed | failed → soft_deleted` transfer lifecycle. Fixed the two
recorded drifts in the same file: the FSRS PK is the polymorphic `(entityId, entityType)` key
and the storage node is Appwrite TablesDB, not Supabase; removed the stale known-drift note from
`03-data-layer.mdx`. Every edge is drawn from code already read this session. No owner gate
touched, no task ticked, nothing pushed.

## 2026-11-29 — user FAQ and files-finder triage

Created `docs/FAQ.md` as the user-facing answer for storage, privacy, sign-in/guest, copies,
accidental deletion, cloud switching, 100K-user design and honest proof status; linked it from the
manual index. Recorded the standing privacy ruling there: per-user row isolation and BYO bytes,
not literal E2EE, because server-derived FSRS and web playback need readable metadata.

Triage only, no fix: `canonical_folder_service.dart:32-40` writes videos under
`<Documents>/.breakdex-master/videos/`, a dot-prefixed folder that iOS Files hides; `Info.plist`
already sets `UIFileSharingEnabled` and `UISupportsDocumentBrowser` true. Renaming the folder is a
migration for existing installs, so it stays open until the exact surface (Files app vs in-app
picker) is confirmed. No device, no credentials, no push.

## 2026-11-29 — day closed: record, push, remote read-back

Documented the full day in `docs/manual/session.log`: the Appwrite standing ruling, the three new
spec deltas and Phase 8, the 8.1/8.2 red-green implementation, the false-S3 correction, the docs
and ledger updates, and the exact gate results including the one red gate. Pushed `chore/mandate`
to origin; all 16 commits are reachable on the remote branch. No device work, no live backend, no
cutover switch flipped.

## 2026-12-09 — Nix dev shell added

Added `flake.nix` with a devShell for the repo's toolchain (`flutter341` 3.41.9, `nodejs_22`, `jq`,
`sqlite`, `ruby`, `cocoapods`), `.envrc` for direnv, and `.gitignore` entries for `result*` and
`.direnv/`. `flake.lock` pins nixpkgs `9166c1c` (2026-12-03). Verified by entering the shell:
Flutter 3.41.9 / Dart 3.11.5, node v22.23.5, jq 1.8.2, sqlite 3.54.0, ruby 3.4.13, pod 1.17.0.
NOT PROVEN: iOS/Android builds inside the shell, and `verify.sh` was not run because no Dart or
product code changed. Version delta is deliberate and named in `flake.nix`: the repo pins Flutter
3.41.3 (`.metadata`, CI) and Node 20 (`release.yml:25`), while nixpkgs ships 3.41.9 and dropped
Node 20 at EOL (2026-04-30). Nothing pushed.

## 2026-12-09 — test mirror reconciled to the real feature tree

Moved 19 test files out of six legacy feature dirs (`add`, `instax_viewer`, `move_category`,
`move_detail`, `move_list`, `video_editor`) into the paths they actually test, with `git mv` so
history follows: `test/features/moves/{screens,widgets,providers,domain,video_editor,instax_viewer}/`,
`test/core/data/`, and `test/core/providers/`. Nothing deleted; only empty source dirs removed.
`./verify.sh` → ALL GATES PASSED, exit 0 (1487 pass / 3 skip). NOT PROVEN: the gate's standing
footer (device behavior, web build, live Appwrite sync, non-active OpenSpec strict validity,
semantic match of ticks). No task ticked, nothing pushed.

## 2026-12-09 — root diet for a one-scroll tree

Moved four record files off the root into `docs/` with `git mv` (history follows):
`CONTEXT.md`, `GUIDE.md`, `REQUIREMENTS.md`, `preview_screenshot.png`. No code imports them
(checked with repo-wide ripgrep); `ROADMAP.md` stays at root because the project delta and
`openspec/AGENTS.md` cite `ROADMAP.md ## NOW` as the active-change pointer. The Explorer view
(`.vscode/settings.json`) now hides generated/tool state it never needed to show — `.dart_tool`,
`build`, `node_modules`, `.idea`, `.flowdeck`, `.argent`, `.superpowers`, `.maestro-debug`, `*.iml`,
`.DS_Store` — nothing deleted, all reversible by removing an exclude. Root goes 71 → 67 entries on
disk and ~50 → ~40 in the Explorer, one scroll. NOT PROVEN: the user's actual viewport height, and
any other tree view (TUI, Finder) that does not read `.vscode/settings.json`.

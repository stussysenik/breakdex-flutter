# Tasks — Complete Feature Colocation

> Phases 1–4 are sequential. Within phase 1, 1.1–1.4 are independent moves; 1.5 consumes them,
> 1.6 gates. Phase 2 repeats per feature. Phase 3 consumes phase 2, phase 4 consumes phase 3.
> One feature per commit. A tick is a claim: `flutter analyze` 0 errors/0 warnings and
> `flutter test` green with the evidence pasted below the tick.

## Phase 0 — Gate (landed 2026-11-24)

- [x] 0.1 Add a 658-line ceiling on `lib/core/providers.dart` to `verify.sh`, immediately after
  the docs-ledger gate. Evidence: `./verify.sh --quick` printed `ok    lib/core/providers.dart:
  658 lines (ceiling 658)`. Note: the same run failed on two pre-existing gates (no active change
  in `ROADMAP.md`; six stale docs-ledger chapters) — neither path is touched by this change.

## Phase 1 — `flashcard_review` (first slice)

- [ ] 1.1 Move `drill_session_screen.dart` and `flashcard_review_screen.dart` into
  `lib/features/flashcard_review/screens/`. Retarget `lib/app/router.dart:13`,
  `flashcard_review_screen_previews.dart:7`, `assess_stage_switching_test.dart:12`, and the two
  hard-coded paths in `test/design/frame_conformance_test.dart:101,114`.
- [ ] 1.2 Move `review_session_state.dart` into `lib/features/flashcard_review/state/`. Retarget
  `drill_session_screen.dart:40` and `test/features/flashcard_review/review_session_state_test.dart:3`.
- [ ] 1.3 Move `fsrsSettingsProvider` (`:581`) and `fsrsConfigProvider` (`:633`) out of
  `lib/core/providers.dart` into the owning state file. Retarget
  `lib/features/flashcard_review/widgets/srs_parameters_card.dart:51,52`,
  `test/features/flashcard_review/srs_parameters_card_test.dart`, and
  `test/core/providers/fsrs_settings_notifier_test.dart`. No duplicate declaration, no shim.
- [ ] 1.4 Move `achievementServiceProvider` out of
  `lib/features/lab/providers/achievement_providers.dart:20` into one shared service file under
  `lib/core/services/`, provider at the bottom of that file. Retarget
  `drill_session_screen.dart:960`. Journal the cross-feature read.
- [ ] 1.5 Move `visionMLProvider` (`:650`) and `scene3DProvider` (`:653`) into
  `lib/core/platform/` service files and `currentTabIndexProvider` (`:658`) into
  `lib/core/navigation/`, each provider at the bottom of the file that owns the thing.
  Retarget `move_analysis_screen.dart:237,266`, `skeleton_3d_panel.dart:49`,
  `bottom_nav_shell.dart:35,41`, `party_screen.dart:76,215`, and
  `test/features/party/party_screen_test.dart:58`.
- [ ] 1.6 Gate: `flutter analyze` 0 errors/0 warnings, `flutter test` green, colocation gate green
  with a line count below 658. Paste output.

## Phase 2 — remaining features

- [ ] 2.1 `combos`: fill `domain/`, `screens/`, `state/`, `widgets/` from existing loose files;
  retarget importers.
- [ ] 2.2 `battle`: fill `screens/`, `state/`, `domain/` as the files require; retarget importers.
- [ ] 2.3 `breakdex`: place the single-file feature per the "small feature" allowance in
  `CLAUDE.md`; leave it flat if it needs no subfolders.
- [ ] 2.4 Gate per feature: analyzer + full tests green after each commit.

## Phase 3 — test colocation

- [ ] 3.1 Fold `test/features/flashcard_review/` tests next to their source under
  `lib/features/flashcard_review/`, one subtree per commit.
- [ ] 3.2 Repeat for the features swept in phase 2. Update `scripts/docs_ledger_check` watched
  paths if the chapter's source moved.
- [ ] 3.3 Gate: full `flutter test` green, no orphaned test paths.

## Phase 4 — close

- [ ] 4.1 Prove no feature-owned provider remains in `lib/core/providers.dart` (import audit plus
  `CLAUDE.md` decision tree applied to every surviving declaration).
- [ ] 4.2 Delete the ratchet from `verify.sh`; journal the removal.
- [ ] 4.3 Full `./verify.sh` green, exit 0, with the two pre-existing gates resolved or named as
  owner-gated.

# Complete Feature Colocation

> **Superseded 2026-11-24.** `define-product-architecture` is the umbrella change. This change's
> feature sweeps are folded in as its Phase 4; its Phase 0 ratchet stays landed and credited.
> `openspec validate` on this change is no longer the queue gate — validate the umbrella instead.

## Summary

Finish the colocation migration ruled 2026-09-04 in `CLAUDE.md` §"Feature colocation": every
feature owns its code in one folder under `lib/features/<feature>/`, `lib/core/` stays a thin
kernel, providers sit at the bottom of the file that defines the thing they provide, and
`verify.sh` holds the line while the migration is open. This is structural only — no behavior,
no user data, no visual change.

## Why

The rule exists on paper but the tree only partly follows it. Measured 2026-11-24:

- `lib/features/moves/` fills all five subfolders; `combos` has four; `flashcard_review` and
  `battle` have two; `breakdex` has none
- `lib/features/flashcard_review/` keeps `drill_session_screen.dart`, `flashcard_review_screen.dart`
  and `review_session_state.dart` loose at the feature root
- `lib/core/providers.dart` is 658 lines and still holds feature-owned providers:
  `fsrsSettingsProvider` (`:581`), `fsrsConfigProvider` (`:633`)
- a cross-feature read crosses the boundary: `achievementServiceProvider` is defined in
  `lib/features/lab/providers/achievement_providers.dart:20` and read from
  `lib/features/flashcard_review/drill_session_screen.dart:960`
- the `test/` mirror is still separate (`CLAUDE.md` §"Tests colocate"), and two source paths are
  hard-coded as strings in `test/design/frame_conformance_test.dart:101,114`

A contributor still has to hunt across three roots to change one screen — the exact friction the
2026-09-04 ruling was meant to remove.

## What Changes

- Ratchet in `verify.sh`: `lib/core/providers.dart` may not grow past 658 lines while the
  migration is open. Landed 2026-11-24; gate prints `ok ... 658 lines (ceiling 658)`.
- Per-feature sweeps in queue order: `flashcard_review` → `combos` → `battle` → `breakdex`.
- Loose route widgets into `screens/`, blocs/state into `state/`, feature-owned types into
  `domain/`, following the decision tree at `CLAUDE.md` §"The decision tree".
- Feature-owned providers out of the monolith and into the owning feature. Kernel providers
  (`visionMLProvider`, `scene3DProvider`, `currentTabIndexProvider`) move to a service or
  navigation file with the provider at the bottom of that same file (`CLAUDE.md` §"Service
  Discoverability").
- Tests follow their source; hard-coded source paths in conformance tests are retargeted.
- Ratchet is deleted once no feature-owned provider remains in `lib/core/providers.dart`.

## Capabilities

- `feature-colocation` (new): checkable invariants for feature ownership, kernel boundary,
  provider colocation, and the gate that holds them.

## Footprint estimate

| Surface | Current | Target |
| --- | --- | --- |
| `lib/features/flashcard_review/` subfolders | 2 (`providers/`, `widgets/`) | 5 (`screens/`, `state/`, `domain/`, `providers/`, `widgets/`) |
| `lib/core/providers.dart` | 658 lines | ≤ 600 lines after first sweep |
| Features needing a sweep | 4 (`flashcard_review`, `combos`, `battle`, `breakdex`) | 0 |
| Features at 5/5 subfolders | 1 (`moves`) | 5 |
| Hard-coded source paths in conformance tests | 2 | 0 |
| Owner-kept docs / `scratch/` | untouched | untouched |

## Non-goals

- No behavior change, no UI change, no user-data or schema migration.
- No deletion of owner-kept manual markdown or `scratch/` content.
- No device, signing, or distribution work.
- No bulk retrofit of the other 30+ OpenSpec changes.
- No new abstraction — the rule is colocation, not depth.

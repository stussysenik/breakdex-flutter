# Design — Complete Feature Colocation

## Rulings

1. **One feature, one folder.** If a file serves exactly one feature it moves into that feature's
   matching subfolder. Three-way imports do not promote it to `core/` when a feature can be named.
2. **Kernel stays kernel.** `lib/core/` keeps only `design/`, `platform/`, `database/`, `sync/`,
   `navigation/`, `utils/` (`CLAUDE.md` §"What stays in `lib/core/`"). Feature-specific stragglers
   move out; they are not given an exception.
3. **Provider follows definition.** A provider lives at the bottom of the file that defines its
   service or state (`CLAUDE.md` §"Service Discoverability" rule 2). Moving a provider moves its
   declaration with it; imports are retargeted, never duplicated with a re-export shim.
4. **Cross-feature reads are explicit.** `achievementServiceProvider` is read from
   `flashcard_review` but defined in `lab`. Move the service and its provider into one shared
   service file under `lib/core/services/` and record the cross-feature call in `JOURNAL.md`.
   Do not silently keep the `lab` import.
5. **Ratchet, not rewrite.** The 658-line ceiling freezes the monolith. Each sweep shrinks it.
   Deleting the gate is the last task, not the first.
6. **Conformance tests are consumers.** `test/design/frame_conformance_test.dart` holds source
   paths as strings; those strings are updated in the same commit as the move so the test keeps
   proving the same surface.

## Trade-offs

- **Move vs. shim.** A re-export shim would keep imports stable but would leave two homes for one
  fact. Rejected: colocation is the whole point. Imports are retargeted in the same commit.
- **Full tree vs. feature queue.** A single repo-wide move would be one large unverifiable diff.
  Rejected: one feature per slice, each with `flutter analyze` and `flutter test` evidence.
- **Ratchet vs. hard ban.** Failing any provider in `lib/core/providers.dart` immediately would
  strand the existing 658 lines. Rejected: a ceiling is enforceable today and shrinks to zero.

## Sequence

Phases 1–4 are sequential. Within phase 1, tasks 1.1–1.4 are independent file moves; 1.5 consumes
all of them and 1.6 gates the phase. Phase 2 repeats the same shape per feature. Phase 3 consumes
phase 2. Phase 4 consumes phase 3.

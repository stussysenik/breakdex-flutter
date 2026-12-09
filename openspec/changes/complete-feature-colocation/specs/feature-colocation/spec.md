# feature-colocation

A feature's code has one home. These requirements make the 2026-09-04 colocation ruling in
`CLAUDE.md` checkable rather than advisory.

## ADDED Requirements

### Requirement: Feature ownership

A file that serves exactly one feature SHALL live in that feature's folder under
`lib/features/<feature>/`, in the matching subfolder (`screens/`, `widgets/`, `providers/`,
`state/`, `domain/`). A feature may omit subfolders it does not need.

#### Scenario: New feature code is added

- **WHEN** a contributor adds a widget, screen, state machine, or domain type used by only one
  feature
- **THEN** the file SHALL be placed in that feature's matching subfolder
- **AND** no new file SHALL be added to `lib/core/` for it

#### Scenario: A file is imported by one feature but named as a straggler in `core/`

- **WHEN** a file under `lib/core/` is specific to a named feature
- **THEN** it SHALL be moved to that feature
- **AND** its importers SHALL be retargeted in the same commit, with no re-export shim left behind

### Requirement: Kernel boundary

`lib/core/` SHALL contain only `design/`, `platform/`, `database/`, `sync/`, `navigation/`, and
`utils/`. A provider or service with a nameable feature owner SHALL NOT remain in the monolith
`lib/core/providers.dart`.

#### Scenario: A feature-owned provider is found in the monolith

- **WHEN** a provider in `lib/core/providers.dart` serves one feature
- **THEN** it SHALL move to the owning feature's `state/` or `providers/` folder
- **AND** the line count of `lib/core/providers.dart` SHALL decrease

#### Scenario: A kernel provider is relocated

- **WHEN** a kernel provider (`visionMLProvider`, `scene3DProvider`, `currentTabIndexProvider`) is
  moved out of the monolith
- **THEN** it SHALL be declared at the bottom of the service or navigation file that defines the
  thing it provides
- **AND** every consumer SHALL import that file directly

### Requirement: Ratchet during migration

While any feature-owned provider remains in `lib/core/providers.dart`, `verify.sh` SHALL fail if
the file grows beyond the recorded ceiling of 658 lines.

#### Scenario: A provider is appended to the monolith

- **WHEN** `lib/core/providers.dart` exceeds 658 lines
- **THEN** `./verify.sh --quick` SHALL print a FAIL line naming the file, the actual count, and
  the ceiling
- **AND** the gate SHALL set the overall result to failure

#### Scenario: Migration completes

- **WHEN** no feature-owned provider remains in `lib/core/providers.dart`
- **THEN** the ratchet SHALL be removed from `verify.sh` in a dedicated commit
- **AND** the removal SHALL be recorded in `JOURNAL.md`

### Requirement: Conformance consumers follow moves

A test that names a source path as a string SHALL be retargeted in the same commit that moves the
source file.

#### Scenario: A route widget moves into `screens/`

- **WHEN** `flashcard_review_screen.dart` or `drill_session_screen.dart` changes path
- **THEN** the path strings in `test/design/frame_conformance_test.dart` SHALL name the new paths
- **AND** `flutter test` SHALL remain green

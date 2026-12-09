# repo-topology

## ADDED Requirements

### Requirement: Root ownership

Every top-level entry in the repository SHALL be named in `docs/dev/REPO-TOPOLOGY.md` with a
pinned/movable classification, an owner, and a one-line reason to exist.

#### Scenario: A new top-level entry is added

- **WHEN** a commit creates a new file or directory at the repository root
- **THEN** the topology conformance test SHALL fail until the entry is named in the manifest
- **AND** the manifest SHALL state which tool or owner requires it

#### Scenario: An entry has no owner

- **WHEN** a root entry cannot be tied to a toolchain contract, a product surface, or an owner
- **THEN** it SHALL be deleted rather than relocated
- **AND** git history SHALL be the only undo path

### Requirement: Pinned roots

The toolchain-pinned roots SHALL NOT be moved into a nested layout: `lib/`, `test/`, `assets/`,
`android/`, `ios/`, `web/`, `pubspec.yaml`, `analysis_options.yaml`, `l10n.yaml`, `build.yaml`,
`.metadata`, `openspec/`, `docs/`, `scripts/`, `status.sh`, `verify.sh`.

#### Scenario: A restructure proposes `apps/client/`

- **WHEN** a change would move a pinned root beneath a new parent directory
- **THEN** the change SHALL be rejected in review
- **AND** frontend replaceability SHALL be delivered through the backend seam instead

### Requirement: Dead configuration cannot return

`firebase.json` SHALL NOT exist, and the `convex` package SHALL NOT be declared in
`package.json` or `package-lock.json`.

#### Scenario: A vendor config is reintroduced

- **WHEN** a commit adds `firebase.json` or re-adds the `convex` dependency
- **THEN** the conformance test SHALL fail with the exact prohibited path or package name

### Requirement: Backend grouping

Backend artifacts SHALL live under `backend/`: the server Functions under `backend/functions/`
and the declarative schema at `backend/appwrite.config.json`.

#### Scenario: A Function path is moved

- **WHEN** a Function or the schema file changes path
- **THEN** every CLI command, script, runbook, and docs watch list naming the old path SHALL be
  retargeted in the same commit
- **AND** the Functions SHALL still compile and the schema SHALL still deploy

# contracts

## ADDED Requirements

### Requirement: Single wire schema

The sync wire shape SHALL be defined once under `contracts/` and SHALL be the source from which
both the Dart client types and the TypeScript studio types are generated.

#### Scenario: A sync payload field changes

- **WHEN** a field is added, removed, or retyped in the wire schema
- **THEN** the generated Dart and TypeScript surfaces SHALL both change in the same commit
- **AND** a generated-code drift check SHALL fail if either surface is stale

#### Scenario: A breaking wire change is proposed

- **WHEN** a change would remove a field or change an existing field's type
- **THEN** a new schema version SHALL be created instead of mutating the current one
- **AND** additive fields SHALL be optional so existing consumers keep working

### Requirement: Vendor seam

All consumers SHALL depend on the `SyncBackend` interface. Concrete vendor clients SHALL appear
only inside the adapter directory.

#### Scenario: A consumer needs a backend call

- **WHEN** application code, a backfill, or the web studio requests a sync operation
- **THEN** it SHALL cross the `SyncBackend` interface
- **AND** it SHALL NOT import a vendor client directly

#### Scenario: A vendor import leaks

- **WHEN** a vendor client import appears outside the adapter directory
- **THEN** the conformance test SHALL fail with the file path and the prohibited import

### Requirement: Interface stability

The `SyncBackend` interface SHALL keep exactly four members: `providerType`, `push`, `pull`, and
`subscribe`. Deeper behavior SHALL be added behind the interface, not to it.

#### Scenario: A new capability is needed

- **WHEN** a requirement seems to need a fifth method on `SyncBackend`
- **THEN** the requirement SHALL be expressed through the existing four members
- **AND** the change SHALL be split if it cannot be

### Requirement: Boundary validation

The server Functions SHALL validate incoming payloads against the wire schema at the system edge
and SHALL trust validated values internally.

#### Scenario: An untrusted payload arrives

- **WHEN** a Function receives a client payload
- **THEN** it SHALL validate shape and types at the boundary
- **AND** invalid input SHALL return one consistent error shape
- **AND** internal helpers SHALL not repeat validation

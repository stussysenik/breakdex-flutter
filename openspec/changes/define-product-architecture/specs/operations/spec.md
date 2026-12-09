# operations

## ADDED Requirements

### Requirement: Conflict strategy per collection

Every persisted collection SHALL be assigned exactly one conflict strategy in a decision table
covering both the server tables and the local Drift entities: `lww`, `additive`, `optimistic`, or
`derived`.

#### Scenario: A client attempts to push a server-authoritative collection

- **WHEN** a collection classified `optimistic` or `derived` is sent through `SyncBackend.push`
- **THEN** the operation SHALL be rejected
- **AND** the conformance test SHALL fail if that entity is wired for client LWW

#### Scenario: A new collection is added

- **WHEN** a table or Drift entity is introduced
- **THEN** the decision table SHALL gain a row before the collection ships
- **AND** the row SHALL name both the conflict strategy and the write authority

#### Scenario: A derived collection is pulled

- **WHEN** a `derived` entity such as `fsrsCards` is synchronized
- **THEN** the client SHALL pull and subscribe but SHALL NOT push it
- **AND** the server reducer SHALL remain the only writer

### Requirement: Recovery targets and proven restore

Recovery Point Objective and Recovery Time Objective SHALL be written down in `docs/dev/RECOVERY.md`
before retention policy is chosen.

#### Scenario: Backup retention is configured

- **WHEN** a retention policy is set
- **THEN** it SHALL keep frequent recovery points for 7–14 days and weekly points for 4–8 weeks
- **AND** it SHALL keep one encrypted copy outside the primary hosting account
- **AND** that copy SHALL use credentials distinct from the application runtime

#### Scenario: A restore drill is due

- **WHEN** more than 90 days have passed since the last recorded restore
- **THEN** a restore into an isolated instance SHALL be performed
- **AND** the measured data age and elapsed recovery time SHALL be recorded in `RECOVERY.md`
- **AND** representative records SHALL be validated after the restore

### Requirement: Minimum solo observability

The operator SHALL receive grouped error alerts, an external uptime check on a route that touches
the database, and alerts for backup failure or stale backup age.

#### Scenario: A backup silently stops

- **WHEN** no successful backup has completed for two retention intervals
- **THEN** an alert SHALL be raised on the same day
- **AND** the alert SHALL name the last successful backup time

#### Scenario: A support question needs user history

- **WHEN** an operator must answer what happened to one user
- **THEN** `DiagnosticsLog.export()` SHALL provide the retained, redacted buffer
- **AND** no separate metrics pipeline SHALL be required to answer it

### Requirement: Expand-contract migrations

A destructive schema change SHALL be split into an additive expand step, a dual-write or backfill
step, and a later contract step.

#### Scenario: A column is renamed

- **WHEN** a rename or drop is proposed
- **THEN** the expand release SHALL add the new nullable shape while old code keeps working
- **AND** a later release SHALL remove the old shape only after dual-write is verified
- **AND** a pre-change recovery point SHALL be recorded before the expand step

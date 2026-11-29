# user-profile

## ADDED Requirements

### Requirement: A private profile exists one-to-one with the Appwrite account

The system SHALL store a profile in an Appwrite `profiles` table whose row id is the Appwrite
`userId`. The row SHALL use the descriptive envelope from task 1.1 (`id`, `userId`, `updatedAt`,
`clientOpId`, `payload`) and SHALL carry owner-only row permissions. The `payload` SHALL contain
only `displayName` and `avatarUrl`, both nullable. No field SHALL be visible to another user.

The profile SHALL mirror locally in an additive Drift `UserProfiles` table keyed by `userId`.
No existing table, column, or row SHALL be altered, renamed, or deleted by this addition. A
local-only user SHALL continue to work with no profile row present.

#### Scenario: First Appwrite sign-in creates an empty profile
- **WHEN** a user signs in through Appwrite for the first time and no `profiles` row exists
- **THEN** an empty profile row is created for that `userId` and no existing local row is modified

#### Scenario: Local-only user is untouched
- **WHEN** the app runs without an Appwrite session
- **THEN** all local features work exactly as before and no profile row is created

#### Scenario: Profile stays private
- **WHEN** any other authenticated user queries the `profiles` table
- **THEN** no row belonging to a different `userId` is returned

### Requirement: Profile edits are idempotent and last-write-wins

Profile updates SHALL cross the `SyncBackend` seam with record-level LWW on `updatedAt` and
`clientOpId` idempotency, behind the same per-entity kill-switch pattern as every other entity.
A fresh device SHALL hydrate the profile together with the library via `hydrateAllFromBackend`.
A profile SHALL NOT be hard-deleted; removal follows account deletion, which is out of scope.

#### Scenario: Two devices edit the same profile
- **WHEN** the same `clientOpId` is pushed twice, or two devices write different `displayName`
  values with different `updatedAt` clocks
- **THEN** the duplicate is ignored and the higher-clock value wins on both devices

#### Scenario: Fresh device restores the profile
- **WHEN** a signed-in device with an empty local store hydrates from the backend
- **THEN** its profile matches the backend row without creating a second row

## Non-goals

No public or shareable profile, no bio, no social graph, no cross-user visibility, and no
profile-driven discovery. Those reverse `CLAUDE.md:141` and
`align-cross-client-foundations/specs/multi-user-sync-model/spec.md:5-10` and need a fresh owner
ruling before any spec is written.

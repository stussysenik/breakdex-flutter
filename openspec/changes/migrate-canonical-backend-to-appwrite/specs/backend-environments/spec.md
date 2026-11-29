# backend-environments

## ADDED Requirements

### Requirement: Cloud Start is production and local self-host is development

The released backend SHALL run on Appwrite Cloud **Start** (from $10/month). The **Free** plan
SHALL NOT be used for production because it allows 2 Functions against this repo's 3, freezes at
limits, and pauses after one week of inactivity. Hosted project environments (dev/staging/QA) are
**Pro and Enterprise only, beta, 3 per project, 100-user cap**; they SHALL NOT be assumed on
Start. Development SHALL use a locally self-hosted Appwrite instance via Docker CLI, addressed
through configuration rather than code changes.

#### Scenario: Developer switches from dev to production without editing Dart
- **WHEN** a developer points the CLI and client at the production endpoint/project
- **THEN** the same `SyncBackend` code runs against either instance with only `.env.local` and
  CLI config changing

#### Scenario: Budget cap is on at launch
- **WHEN** the production project is provisioned
- **THEN** the Start plan's budget cap and alerts are enabled before the first real user

### Requirement: Repository holds no credentials and no hosted-provisioning steps

Configuration files in the repo SHALL contain only project IDs, endpoints, and resource
definitions. All keys, secrets, and OAuth client credentials SHALL live in gitignored
`.env.local` or the Appwrite console. Provisioning the cloud project, Google OAuth provider,
registered web origins, and per-entity kill-switch flips SHALL remain owner-gated and SHALL be
recorded in `owner-verification-passes` where a device or a login is required.

#### Scenario: A fresh checkout contains no usable secret
- **WHEN** the repository is cloned without `.env.local`
- **THEN** no credential is present and no client can authenticate until the owner supplies one

#### Scenario: Cutover waits for the physical-device proof
- **WHEN** Phase M device gates (M.1, M.2, M.4, M.5) remain unticked
- **THEN** no per-entity kill switch is flipped to production and Drift stays canonical on-device

### Requirement: Self-host exit stays rehearsable

The self-host runbook SHALL stay current for a CX23-class VPS (2 vCPU / 4 GB / 40 GB NVMe), with
the eight production items signed off (TLS, scaling, rate limits, SMTP, monitoring, backups,
updates, debugging) before any real user is moved. The stale CX22 SKU SHALL be corrected. The
cutover SHALL be a configuration swap on the same `SyncBackend` implementation, with device
re-backfill as the data path and no vendor-specific rewrite.

#### Scenario: Exit rehearsal without burning cloud data
- **WHEN** the owner rehearses the exit against a copy of real data
- **THEN** re-backfill reproduces the library on the self-hosted instance and the cloud project
  is not decommissioned until the restore drill passes

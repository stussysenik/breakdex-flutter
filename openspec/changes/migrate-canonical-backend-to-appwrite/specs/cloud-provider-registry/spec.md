# cloud-provider-registry

## ADDED Requirements

### Requirement: Every implemented storage provider has a registry case

`cloudProvidersProvider` SHALL instantiate every enabled row in the `sync_providers` table whose
`providerType` matches a class implementing `CloudProvider` under `lib/core/sync/providers/`.
The switch SHALL cover `icloud`, `gdrive`, and `s3`; an uncovered type SHALL be skipped rather than
crashing the stream. A conformance test SHALL fail when an implemented provider has no case.

#### Scenario: An S3 row resolves to its provider
- **WHEN** an enabled `sync_providers` row has `providerType: 's3'` and a valid `configJson`
- **THEN** the registry returns an `S3Provider` whose endpoint, bucket, region and credentials
  match that row

#### Scenario: A malformed row is isolated
- **WHEN** one row carries invalid `configJson`
- **THEN** that row is skipped and every other enabled provider is still returned

### Requirement: Registry registration is not a claim of working I/O

Registration of `S3Provider` SHALL NOT be read as a claim of working I/O. It is a structural
adapter: `authenticate()` sets a local flag and transfer methods are stubs. Registration SHALL NOT
enable a setup UI, SHALL NOT reach a live endpoint, and SHALL NOT be counted as a verified backup
sink. Real S3 support (SigV4 signing, HEAD verification, multipart upload) SHALL remain a separate
task gated on owner credentials and network proof.

#### Scenario: No false success from a structural sink
- **WHEN** an S3 row exists but the real I/O task is unticked
- **THEN** no setup UI offers S3 and no verification report counts it as an off-device copy

#### Scenario: Config shape is stable before credentials exist
- **WHEN** `S3ProviderConfig` is serialised into `sync_providers.configJson` and read back
- **THEN** all five fields survive the round trip and `region` defaults to `us-east-1`

## Non-goals

No new dependency, no live endpoint test, and no S3 credential entry UI in this change.

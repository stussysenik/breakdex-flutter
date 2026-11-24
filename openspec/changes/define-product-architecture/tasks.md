# Tasks — Define Product Architecture

> Phases 0–5 are sequential. Phase 0 is owner-gated and blocks vendor-specific work in Phase 2;
> it does not block Phase 1 or Phase 4. One commit per phase slice. A tick is a claim backed by
> `openspec validate --strict` for specs, `verify.sh --quick` for gates, or a named owner ruling.

## Phase 0 — Owner rulings (one-way doors)

- [ ] 0.1 Owner rules backend vendor. Recommendation: keep Appwrite; alternative: adopt Convex.
  Record in `docs/manual/DECISIONS.md` with status `agreed`, holder `owner`, evidence links, and
  alternatives considered.
- [ ] 0.2 Owner rules hosting: managed Appwrite Cloud (recommended) or self-host. Record in
  `DECISIONS.md`; note the `APPWRITE_SELFHOST_*` standby block in `docs/manual/04-sync.mdx:148`.
- [ ] 0.3 Owner confirms which artifact paths in `scratch/`, `screenshots/`, `mock_documents/`, and
  `.superpowers/brainstorm/` are hand-kept notes and therefore hands-off. Record the list.
- [ ] 0.4 Scholar pass: add `docs/manual/READINGS.md` entries for the external sources cited in
  `design.md`. No decision is promoted to `agreed` before this lands.

## Phase 1 — Topology manifest and dead config

- [ ] 1.1 Write `docs/dev/REPO-TOPOLOGY.md`: all 43 current root entries, each with pinned/movable,
  owner, and one-line reason. Mark pinned paths by the tool that requires them.
- [ ] 1.2 Delete `firebase.json` and the `convex` dependency from `package.json` and
  `package-lock.json`. Add a conformance test that fails if either returns.
- [ ] 1.3 Add a topology conformance test: every top-level entry present on disk is named in
  `REPO-TOPOLOGY.md`; an unlisted entry fails the gate. Update `scripts/docs_ledger_check` watches.
- [ ] 1.4 Gate: `verify.sh --quick` green on the two pre-existing failures resolved or named
  (no active change in `ROADMAP.md`; six stale docs-ledger chapters).

## Phase 2 — Group backend artifacts

- [ ] 2.1 Move `functions/` to `backend/functions/` and `appwrite.config.json` to
  `backend/appwrite.config.json`; retarget all CLI commands, scripts, and docs watch lists in the
  same commit.
- [ ] 2.2 Prove the five Functions still compile and the declarative schema still deploys from the
  new path; paste output.
- [ ] 2.3 Update `docs/manual/04-sync.mdx` watches and any runbook that names the old paths.
- [ ] 2.4 Gate: analyzer, full tests, docs ledger green.

## Phase 3 — Contract and seam

- [ ] 3.1 Define `contracts/` wire schema: entity IDs, payload fields, `updatedAt` (whole-second
  LWW), `clientOpId`, cursor, tombstone grace, and one error shape. Additive-only versioning.
- [ ] 3.2 Generate Dart types for the client and TypeScript types for `web-mirror/` from that one
  schema. Prove both generated surfaces are committed and current.
- [ ] 3.3 Add a conformance test: vendor imports (`package:appwrite`, `dart:io` vendor clients,
  `convex`) appear only inside the adapter directory; every other consumer imports `SyncBackend`.
- [ ] 3.4 Add boundary validation in the Functions for the generated schema; keep internal code
  trusting validated types. Refactor no validation into internal helpers.
- [ ] 3.5 Gate: generated-code drift check green, full `flutter test` and `web-mirror` tests green.

## Phase 3A — Operations (solo owner, real user data)

- [ ] 3.6 Write a per-collection conflict-strategy table covering all fourteen Appwrite tables
  plus their Drift counterparts. Assign each one of: LWW, additive merge, optimistic lock or
  server refuse, derived pull-only. Mark `entitlements`, `invites`, and `appConfig` as
  server-authoritative; `fsrsCards` as derived pull-only; `reviewEvents` and note entries as
  additive. Add a conformance test that no refuse or derived entity is pushed through
  `SyncBackend`.
- [ ] 3.7 Define RPO and RTO in `docs/dev/RECOVERY.md`. Set daily retention 7–14 days, weekly
  4–8 weeks, and one encrypted off-platform copy with separate credentials from the app runtime.
- [ ] 3.8 Run a restore drill into an isolated instance from the most recent export. Measure data
  age and elapsed recovery time, validate representative records, and record both in
  `RECOVERY.md`. Set a 90-day repeat reminder.
- [ ] 3.9 Add the minimum solo observability: grouped error alerts, an external uptime check on a
  route that touches the database, and backup-failure/stale-backup alerts. Reuse the existing
  `DiagnosticsLog` export for support questions; add no metrics pipeline.
- [ ] 3.10 Adopt expand-contract migrations: additive step, dual-write/backfill, separate contract
  release. Require a recorded pre-migration recovery point before any destructive schema change.

## Phase 3B — Web delivery

- [ ] 3B.1 Build Flutter web with `flutter build web --wasm --web-content-hash`, retaining the
  generated JS fallback. Prove both targets are emitted and the bootstrap probes capabilities.
- [ ] 3B.2 Set `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy:
  credentialless` on the document response; serve `.wasm` as `application/wasm` with Brotli/Gzip.
- [ ] 3B.3 Verify `index.html` and `flutter_bootstrap.js` are `no-cache` while hashed bundles are
  long-cache, then record the flags in `scripts/distribute.sh web`.

## Phase 4 — Feature colocation (folded in from `complete-feature-colocation`)

- [ ] 4.1 `flashcard_review`: screens, state, domain, providers, and five moved providers; retarget
  all importers and the two hard-coded paths in `frame_conformance_test.dart`.
- [ ] 4.2 `combos`, `battle`, `breakdex`: one commit each, importers retargeted.
- [ ] 4.3 Fold `test/features/*` mirrors next to their source, one subtree per commit.
- [ ] 4.4 When no feature-owned provider remains in `lib/core/providers.dart`, delete the 658-line
  ratchet from `verify.sh` and journal the removal.
- [ ] 4.5 Gate: full `./verify.sh` green, exit 0.

## Phase 5 — Close

- [ ] 5.1 Full `./verify.sh` green with a NOT PROVEN list naming device behavior, live sync, and
  owner visual review.
- [ ] 5.2 Archive `complete-feature-colocation` with a dated note naming this change as the
  superseding umbrella.
- [ ] 5.3 Append the final `session.log` line and record the ruling in `DECISIONS.md`.

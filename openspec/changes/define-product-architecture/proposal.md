# Define Product Architecture

## Summary

One pass over the whole repository's shape, not a per-feature sweep: name every top-level entry's
owner, pin the paths the toolchains require, consolidate unowned artifacts, and make the backend a
replaceable module behind one contract. The goal is a monorepo where the Flutter client, the
Next.js studio, and the server Functions are three consumers of one wire contract — so a frontend
can be replaced without rewriting the backend, and vice versa.

This change supersedes `complete-feature-colocation`: that change's feature sweeps become Phase 4
here. Its Phase 0 gate (658-line ratchet in `verify.sh`) stays landed and credited.

## Why

Evidence gathered 2026-11-24 (screenshot `SCR-20261124-mcbz.png` and repo reads):

- The repository root has **43 entries**. Alongside the toolchain-pinned paths sit unowned
  artifacts: `scratch/` (212K), `screenshots/` (508K), `mock_documents/` (4K),
  `test_fixtures/` (176K), `preview_screenshot.png`, `.maestro-debug/.maestro/tests/…`,
  eight `.superpowers/brainstorm/` directories, and `firebase.json` — a config for a backend
  that `CLAUDE.md` records as removed (`firebase_conformance_test.dart` bans such imports).
- `package.json:43` still declares `convex: ^1.42.1` and `package-lock.json` still resolves it,
  while `docs/manual/04-sync.mdx:157` records that the Convex adapter and Functions were deleted
  at parity in Phase 2.4. Two records disagree about which backend exists.
- The seam is real and already built: `SyncBackend` has four members (`docs/manual/04-sync.mdx:25-37`),
  the codecs are provider-neutral (`:55`), LWW/idempotency/tombstones are server-enforced
  (`:190-195`), and `functions/` holds five Dart Appwrite Functions including `sync-push` and
  `sync-pull`. `appwrite.config.json` declares one database with fourteen tables (`:142-148`).
- What is missing is a **single wire contract** shared by the three consumers. Today the payload
  is an opaque `Map<String, dynamic>` in Dart; the Next.js studio and the Dart Functions each
  reconstruct it by convention. `proto/` exists but covers provenance only, not sync.

Owner's reopened question (2026-11-24): Convex was ruled out 2026-07-05, implemented, reached
parity, and deleted; it now "seems like a good option again." That is a one-way-door question and
is recorded here as owner-gated, not silently decided.

### Solo-operation lens

The owner is the only developer and personally owns every user's data. That reorders the decision:

- **Operational burden at low revenue is the dominant constraint**, not feature superiority. A
  stack that is survivable with a team is fatal when one person is the team
  (https://thehandbook.ai/blog/pick-a-stack-you-can-run-alone).
- **Cognitive load is the real budget.** Vendor count and the number of failure modes held in one
  head matter more than theoretical performance (https://www.webcraftlabz.com/blog/solo-saas-stack).
- **Managed is usually correct for a solo builder**, because the premium buys someone else's
  on-call, backups, and patching; the full cost includes upgrades, restore drills, alerting, and
  opportunity time, not the invoice alone (https://kayed.dev/articles/self-hosting-vs-managed-services).
- **A backup that has never been restored is an unverified claim.** Define RPO/RTO, keep an
  off-platform copy, and run a restore drill every 60–90 days
  (https://indiefounder.me/engineering/database-backups-and-disaster-recovery-for-solo-saas/).
- **Local-first demotes the server to a secondary replica**, which makes the vendor swappable —
  but the server still owns identity, authorization, store-and-forward, and the cross-user read
  model the studio needs (https://tiarebalbi.com/en/blog/local-first-server-sync-relay-architecture).
- **Not every collection is mergeable.** Documents merge; money, quotas, usernames, and
  entitlements must be *refused* by a server-authoritative write path
  (https://loro.dev/blog/crdt-is-not-enough). Breakdex's `entitlements` and `invites` tables are
  refuse rows, not LWW rows — this is a real gap in the current everything-through-`SyncBackend`
  design.
- **Convex has no first-party Dart/Flutter client**, and its team has said a third client state
  machine is "unlikely ~ever" (https://ship.convex.dev/requests/js7dcrtm07s6ysfk7t1m1w5tfs849t11).
  The community options (Dartvex 0.4.2, ~14 stars, June 2026; `convex_flutter` via Rust FFI) are
  not a safe foundation for one person holding production user data. Appwrite ships a Dart SDK.

### Flutter/Dart ecosystem evidence

- **Serverpod 4** (Sept 2026) gives shared Dart models, generated typed clients, Postgres, and
  managed Cloud from $5/mo — but its client SQLite offline sync is explicitly experimental and
  was postponed from 4.1 because the sync protocol can still change
  (https://serverpod.dev/blog/serverpod-4 , https://pub.dev/packages/serverpod/changelog). Its
  primary protocol is its own RPC, not REST, which works against the Next.js studio.
- **PowerSync** is the only mature Flutter sync engine, with a first-class Dart SDK and a Drift
  integration still in beta; Pro starts at $49/mo. Electric Cloud is winding down after
  Databricks acquired Electric (Aug 2026). For single-owner, mostly append-only data the evidence
  favors a hand-rolled idempotent outbox — the conflict policy stays as testable product logic
  (https://www.duskolicanin.com/blog/flutter-offline-first-field-tools-2026 ,
  https://stribog.com/blog/electricsql-powersync-automerge-local-first-sync-engine-sovereign).
- **Conflict strategy is per table, not per app**: LWW for settings, additive merge for events and
  photo sets, optimistic locking for scarce resources, server merge or manual resolution for
  prose (https://www.duskolicanin.com/blog/flutter-offline-first-field-tools-2026). This refines
  the merge/refuse split into a four-strategy table.
- **Flutter web Wasm is production-ready** (stabilized 3.22, 58% of apps compile unchanged, 2x
  frame speed); Flutter 3.50 adds `--web-content-hash`, and multi-threaded skwasm needs COOP/COEP
  headers (https://flutter.dev/blog/try-flutter-web-with-webassembly-week ,
  https://docs.flutter.dev/platform-integration/web/wasm). Web is the ranked #1 product surface,
  so delivery configuration is architecture, not an afterthought.
- **PocketBase is pre-1.0 with an explicit warning against production-critical use** and a single
  maintainer — not a safe home for real user data (https://thegtmdirectory.com/compare/pocketbase-vs-supabase).

## What Changes

### Track A — topology, one pass

1. **Pin the toolchain roots** and state why each cannot move: `lib/`, `test/`, `assets/`,
   `android/`, `ios/`, `web/`, `pubspec.yaml`, `analysis_options.yaml`, `l10n.yaml`, `build.yaml`,
   `.metadata`, `openspec/`, `docs/`, `scripts/`, `status.sh`, `verify.sh`, and the editor/tool
   dotfiles. Moving these would rewrite hundreds of locked references for zero product value.
2. **One manifest** at `docs/dev/REPO-TOPOLOGY.md`: every top-level entry, its owner, its reason
   to exist, and whether it is pinned. One fact, one home.
3. **Consolidate unowned artifacts** into `experiments/` — `scratch/`, `mock_documents/`,
   `screenshots/`, `preview_screenshot.png`, `.maestro-debug/`, `.superpowers/brainstorm/`.
   Owner-kept manual markdown is hands-off and moves only with owner approval. Git history is undo.
4. **Group backend artifacts** under `backend/`: the five Functions and `appwrite.config.json`.
   Retarget every reference (docs watch lists, CLI commands, scripts) in the same commit.
5. **Delete dead config**: `firebase.json`, and the stale `convex` dependency in
   `package.json`/`package-lock.json`, each with a conformance test that fails if it returns.

### Track B — backend seam, one contract

1. **Recommendation: keep Appwrite canonical.** Convex's strengths (ACID transactions, reactive
   queries, generated TypeScript types) do not address Breakdex's actual constraints — local-first
   LWW, idempotent replay, tombstones, and a server-derived FSRS that shares the `fsrs` package
   with the Dart client. Convex has no official Dart client or Dart function runtime; its
   self-hosted backend is single-node, CPU-bound, unsupported, and FSL-licensed. Replatforming
   would buy DX this codebase does not use and cost the Dart seam it does.
2. **"Hassle-free" means managed Appwrite Cloud** ($25/project, self-host remains an install-only
   fallback), not self-hosting either platform. Cloud vs self-host is owner-gated.
3. **Add `contracts/`** as the single source of wire truth: entity IDs, payload fields, the LWW
   clock, `clientOpId`, cursor semantics, and error shape. Generate Dart types for the client and
   TypeScript types for the studio from one schema. Both frontends and all Functions consume it.
4. **Deepen `SyncBackend`**: keep its four-member interface, make the codecs and merge rules the
   tested implementation behind it, and add a conformance test that bans vendor imports outside
   the adapter directory. One adapter today is enough; the seam is justified by the ruled
   swap-ability, not by a second adapter today.
5. **Classify every collection by conflict strategy** in a one-row-per-table decision table: LWW
   (settings, names), additive merge (`reviewEvents`, note entries, media sets), optimistic
   lock or refuse (`entitlements`, `invites`, `appConfig` — server-authoritative), and derived
   pull-only (`fsrsCards`). No client LWW for refuse or derived rows.
6. **Write the recovery contract**: RPO/RTO targets, daily plus weekly retention, an
   off-platform encrypted copy of the database export, and a restore drill on a 90-day cadence.
   Appwrite's managed backup is an input, not the whole plan.
7. **Minimum observability a solo operator will read**: grouped error alerts, an external uptime
   check on a route that touches the database, backup-failure and stale-backup alerts, and the
   existing `DiagnosticsLog` export. Skip tracing and custom metrics pipelines.
8. **Expand-contract migrations**: additive schema steps, dual-write/backfill, and a separate
   contract release. A pre-migration recovery point is mandatory before any destructive change.
9. **Keep the hand-rolled outbox** — no PowerSync/Electric/Serverpod sync engine. Single-owner
   private data plus business conflict rules are better as tested Dart logic than as a vendor's
   default LWW. Serverpod's own offline sync is experimental and its RPC protocol does not serve
   the Next.js studio.
10. **Ship Flutter web as Wasm with the JS fallback and content hashing**, plus the COOP/COEP
    headers multi-threaded renderer needs. The web surface is the product.

## Capabilities

- `repo-topology` (new): every root entry has an owner; pinned paths are immutable; unowned
  artifacts are consolidated; dead config cannot return.
- `contracts` (new): one wire schema feeds Dart and TypeScript; vendor imports stay inside the
  adapter seam; frontend replacement does not require a backend rewrite.
- `operations` (new): per-collection conflict strategy, recovery targets with a proven restore,
  minimal observability, and expand-contract migrations for user data.
- `web-delivery` (new): Wasm + JS dual build, content hashing, and cross-origin isolation headers.
- `complete-feature-colocation` is folded in as Phase 4, not duplicated.

## Footprint estimate

| Surface | Current | Target |
| --- | --- | --- |
| Root entries | 43 | ≤ 30 after consolidation |
| `experiments/` | absent | one home for 7 unowned artifact paths |
| Backend files | `functions/` + root `appwrite.config.json` | `backend/functions/` + `backend/appwrite.config.json` |
| Wire contract definitions | 0 shared schemas | 1 schema, 2 generated client surfaces |
| Dead backend deps/config | 3 (`firebase.json`, `convex` in package.json + lock) | 0 |
| Recovery runbook | absent | 1 with a proven restore drill |
| Collections with a conflict strategy | 0 | 14 tables + Drift counterparts |
| Web build flags | default JS | `--wasm --web-content-hash` + isolation headers |
| Features needing colocation sweep | 4 | 0 (Phase 4) |

## Non-goals

- No behavior, UI, user-data, or schema migration in the client.
- No vendor switch in this change — Appwrite stays canonical pending the owner's ruling.
- No rewrite of Flutter-pinned paths into an `apps/` layout; the deep seams are the contract and
  the backend, not the directory nesting of the toolchain.
- No deletion of owner-kept manual markdown without explicit approval.
- No device, signing, or distribution work.

## Owner-gated decisions

- Backend vendor: keep Appwrite (recommended) or adopt Convex. One-way door; owner rules.
- Hosting: managed Cloud (recommended) or self-host. One-way door; owner rules.
- Moving `scratch/`, `screenshots/`, and brainstorm artifacts: owner must confirm they are not
  hand-kept notes before any move.

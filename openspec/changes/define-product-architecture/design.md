# Design — Define Product Architecture

## Vocabulary

Use the deep-module terms: a **module** has one **interface**; the **seam** is where that interface
lives; an **adapter** satisfies it. `SyncBackend` is the seam. `AppwriteSyncBackend` is the
adapter. The wire schema is part of the interface, not an implementation detail — callers on all
three consumers must know it.

## Evidence

| Claim | Source |
| --- | --- |
| Convex was implemented, reached parity, and deleted in Phase 2.4 | `docs/manual/04-sync.mdx:157` |
| Appwrite is the locked canonical backend (2026-07-05) | root `CLAUDE.md` Canonical stack |
| `SyncBackend` has exactly four members; callers never touch a vendor | `docs/manual/04-sync.mdx:25-37` |
| Payload is an opaque provider-neutral `Map<String, dynamic>` | `docs/manual/04-sync.mdx:43-55` |
| Fourteen tables, per-user row security, Dart Functions | `docs/manual/04-sync.mdx:142-148` |
| `firebase.json` survives although Firebase was excised | repo root + `CLAUDE.md` "Firebase fully removed" |
| Convex still declared in `package.json:43` | repo root |
| Convex self-host is single-node, CPU-bound, unsupported, FSL-licensed | https://docs.convex.dev/self-hosting ; https://stack.convex.dev/self-hosted-develop-and-deploy |
| Convex Cloud charges per developer; self-host breaks even near $1k/mo cloud bill | https://www.convex.dev/pricing ; https://convex-in-prod.dev/posts/self-hosted-roi-lessons-configuration/ |
| Appwrite is permissively licensed, self-hostable, has Dart functions and first-party auth | https://appwrite.io/alternative-to/convex.md |
| Appwrite lacks transactions and automatic reactivity | https://www.convex.dev/compare/appwrite (vendor source, directionally corroborated by https://whichdb.com/compare/appwrite-vs-convex) |
| Solo constraint: operational burden dominates; cognitive load is the budget | https://thehandbook.ai/blog/pick-a-stack-you-can-run-alone ; https://www.webcraftlabz.com/blog/solo-saas-stack |
| Full cost of self-hosting includes upgrades, restore drills, alerting, and opportunity time | https://kayed.dev/articles/self-hosting-vs-managed-services |
| Backups need RPO/RTO, an off-platform copy, and a tested restore every 60–90 days | https://indiefounder.me/engineering/database-backups-and-disaster-recovery-for-solo-saas/ |
| Local-first server owns identity, authz, relay, and cross-user read model | https://tiarebalbi.com/en/blog/local-first-server-sync-relay-architecture |
| Merge vs refuse must be decided per collection; entitlements/quota are refuse rows | https://loro.dev/blog/crdt-is-not-enough |
| Convex has no first-party Dart SDK; a third client state machine is "unlikely ~ever" | https://ship.convex.dev/requests/js7dcrtm07s6ysfk7t1m1w5tfs849t11 ; https://github.com/get-convex/convex-backend/issues/54 |
| Community Dartvex is unofficial, 0.4.2, ~14 stars, tracks JS client 1.51.0 | https://github.com/AndreFrelicot/dartvex/ |
| Serverpod 4 has shared Dart models but experimental, postponed client offline sync | https://serverpod.dev/blog/serverpod-4 ; https://pub.dev/packages/serverpod/changelog |
| Serverpod's primary protocol is generated RPC, not REST — poor fit for a second frontend | https://www.ottomancoder.medium.com/full-stack-dart-with-serverpod-is-ready-for-production-in-2026-839d85b32f19 |
| Mature Flutter sync engine is PowerSync; Electric Cloud is winding down | https://stribog.com/blog/electricsql-powersync-automerge-local-first-sync-engine-sovereign |
| Hand-roll an idempotent outbox when each row has one owner; conflict policy is per table | https://www.duskolicanin.com/blog/flutter-offline-first-field-tools-2026 |
| Flutter web Wasm is production-ready; 3.50 adds content hashing; skwasm needs COOP/COEP | https://flutter.dev/blog/try-flutter-web-with-webassembly-week ; https://docs.flutter.dev/platform-integration/web/wasm |

**Provenance gap:** these external sources have no `docs/manual/READINGS.md` entry yet. A Scholar
pass must record them before any resulting decision is promoted to `agreed` in `DECISIONS.md`.
Vendor comparison pages are interested parties; the operational self-hosting post is independent
field evidence and carries more weight on the reliability question.

## Rulings

1. **Pinned roots are pinned.** A directory the Flutter toolchain, the OpenSpec factory, or the
   conformance tests address by literal path does not move. The screenshot's mess is mostly
   unowned artifacts, not misplaced product code.
2. **One root, one owner.** Every top-level entry is named in `docs/dev/REPO-TOPOLOGY.md` with an
   owner and a reason. An entry with no owner is a deletion candidate, not a relocation candidate.
3. **Backend artifacts group under `backend/`.** This is the only product-code move in Track A;
   every reference is retargeted in the same commit and a conformance test holds it.
4. **One wire contract, two generated surfaces.** `contracts/` owns the schema. Dart client types
   and TypeScript studio types are generated from it. The Functions validate at the boundary and
   trust internally — validation lives at the system edge, never between internal functions.
5. **The seam stays four members.** Adding a fifth method to `SyncBackend` stops the change;
   deeper behavior goes behind the existing interface. Per-user identity, the LWW clock, the
   idempotency key, and the cursor are part of the interface contract, not hidden state.
6. **No second adapter just to justify the seam.** The ruled swap-ability plus the parity test
   already justify it. A Convex adapter is Phase 5 only if the owner rules a vendor change.
7. **Delete dead config with a gate.** `firebase.json` and the `convex` dependency are removed,
   and a conformance test fails if a future commit reintroduces either. A dead config is drift.
8. **Merge or refuse, per collection.** LWW is a merge rule; it cannot refuse a write. The
   `entitlements`, `invites`, and `appConfig` tables are server-authoritative refuse rows and do
   not travel through client LWW. This is a correctness rule, not a preference.
9. **Recovery is a product feature.** RPO/RTO are written down before retention is chosen; a
   backup is only real after a restore drill. One off-platform encrypted copy protects against
   account lockout, which is exactly the local-first risk the vendor swap is meant to mitigate.
10. **Operate nothing you would not notice failing.** The minimum signals are grouped errors, an
    external uptime check that touches the database, and backup-age alerts. The existing
    `DiagnosticsLog` export already serves support questions; do not add a metrics pipeline.
11. **Vendor count is a solo constraint.** Dart and TypeScript are already two production
    languages; the studio is owner-only, not a second product. Adding Convex would add a third
    vendor relationship and an unofficial SDK to a system whose data path already works.
12. **No sync-engine adoption.** Breakdex is private, single-user, and largely append-only; the
    conflict rules are business rules that belong in tested Dart code. Serverpod's experimental
    offline sync, PowerSync's cost, and Electric's cloud wind-down do not beat the shipped
    outbox. Keep the `SyncBackend` seam; do not buy a replacement for it.
13. **Conflict strategy is richer than merge/refuse.** LWW, additive merge, optimistic lock or
    server refuse, and server-derived pull-only are four distinct rows in the decision table.
    Choosing one per collection is a product decision, not a library default.
14. **Web delivery is part of the architecture.** The product surface is Flutter Web; ship
    `--wasm --web-content-hash`, keep the generated JS fallback, and set `Cross-Origin-Opener-Policy:
    same-origin` plus `Cross-Origin-Embedder-Policy: credentialless` on the document response.

## Trade-offs

- **`apps/` monorepo layout vs pinned roots.** A nested `apps/client/` layout reads clean but
  breaks the toolchain's literal paths across scripts, CI, docs watch lists, and conformance tests.
  Rejected: the backend seam and shared contract deliver frontend replaceability without moving
  Flutter's roots.
- **Convex vs Appwrite.** Convex offers ACID and automatic reactivity; Breakdex is local-first
  with a deliberately hand-rolled LWW/idempotency merge and a server-derived FSRS shared with a
  Dart client. Convex has no official Dart client or Dart function runtime, so the migration
  would replace the tested seam and the shared FSRS math. Rejected unless the owner rules it.
- **Self-host vs managed.** Self-hosting either platform means owning upgrades, migrations,
  backups, and scaling. "Hassle-free" points to managed Cloud; the Appwrite self-host block
  stays as a standby, not the default.
- **Contract in `proto/` vs `contracts/`.** `proto/` is provenance-only and protobuf adds a
  codegen toolchain to a JSON wire. `contracts/` with a JSON Schema keeps the existing wire shape
  and generates both Dart and TypeScript. Chosen.

## Sequence

Phases 0–5 are sequential. Phase 0 is owner-gated and blocks Phase 2's vendor-specific work, but
not Phase 1's topology manifest or Phase 4's feature sweeps.

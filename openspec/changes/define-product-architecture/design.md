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

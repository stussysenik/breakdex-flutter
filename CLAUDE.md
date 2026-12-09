# Breakdex — Unified Agent Contract (Claude, Gemini & Codex)

Canonical, load-bearing rulings for any agent working in this repo. Read this first; it names
the decided stack so you don't re-derive ground truth every session. Global craft mandates
(`~/.claude/CLAUDE.md`, `~/CLAUDE.md`, and `~/.gemini/GEMINI.md`) still apply and take precedence where they conflict.

## Shared agent entry points

`GEMINI.md` is a **symlink** to `CLAUDE.md`. This file is the single source of truth for both Claude and Gemini agents. Never replace the symlink with a standalone copy — if one drifts, the other becomes a stale duplicate and the contract breaks. The `.gemini/skills/diagnose/` skill mirrors `.claude/skills/diagnose/` and should stay in sync for the same reason.

`CODEX.md` follows the same rule: it must be a symlink to `CLAUDE.md`, not a copied file.
Codex therefore reads the same factory contract, session lanes, gates, locked stack, and
release rules as Claude and Gemini. If an agent-specific note is needed, add it here only
when it is true for the shared workflow; otherwise put tool-local behavior in the tool's
home-level instructions.

## Instruments — ported from valoric (2026-07-27)

Two root entry points make the prose rules below machine-checkable:

- **`./status.sh`** — the derived board: active change, next unticked task, git state,
  queue size. Derived, never stored — it only reads ROADMAP.md, tasks.md, and git.
  Run it at session start; when it disagrees with an assumption, the board wins.
- **`./verify.sh`** — the cumulative binary-truth gate (§9 instrument): ledger drift
  (`scripts/verify_ledger.sh`), openspec `--strict` on the active change, docs ledger,
  l10n, analyzer, full test suite. `--quick` skips tests for the edit loop; a done-claim
  requires the full run, exit 0.
- **Every gate prints what it did NOT prove.** A green run is a claim about exactly the
  listed layers, nothing more (device / web runtime / live sync stay owner-verified).
- The `/diagnose` skill (`.claude/skills/diagnose`) is the reading protocol: run the
  instruments, map failures to fixes, report proven vs NOT PROVEN.
- Commit boundaries: gate passed, task closed, bug fixed — not every file saved.

### Dart MCP server — the live-runtime instrument

Registered project-scope in `.mcp.json` as `dart` (`dart mcp-server`, ships in the Dart SDK
— no install, no pinned version to drift). It attaches to the Dart Tooling Daemon of a
running app and closes the edit→result loop without a rebuild: hot reload, runtime errors
and widget-tree reads off the live isolate, analyzer diagnostics, `pub` operations, and
`flutter test` runs.

What it is for and what it is not:

- **It reports; it does not judge.** A screenshot or a widget-tree read proves a widget
  mounted and what it measures. It is never evidence a surface *looks* right — visual
  review stays owner-gated, and driving a browser to form an opinion about a look remains
  banned (`~/CLAUDE.md` → Workflow).
- **It does not replace `verify.sh`.** A hot reload proving a frame rendered is not a
  passing gate. A done-claim still needs the full run, exit 0.
- **Its findings are session state, not the record.** Anything learned through it lands in
  the change's `tasks.md` like any other finding, or it did not happen.
- Project scope means it is trust-gated on first use per machine — approve it once; the
  registration itself is checked in, so Claude, Gemini, and Codex all get the same tool.

## Operating manual — `docs/manual/FACTORY.md`

`CLAUDE.md` is the law — what must be true. `FACTORY.md` is the mechanism — how the law
is executed and verified. The two never disagree; if they do, CLAUDE.md wins and FACTORY.md
is the bug.

FACTORY.md defines:

- **Three session types** (Scholar / Teacher / Student) — never mixed in one session
- **Six records** and their provenance interlock
- **The session-start protocol**
- **Gate rules and standing bars**

Read FACTORY.md before your first task in any session. The quick reference lives here;
the full operating manual lives there.

## Session types — never mixed

**Spec-only is the default lane (ruled 2026-08-02).** Unless the owner names a change and
says implement it, a session is a **Teacher** session: it converges on one question and
leaves an OpenSpec change on disk. Not "write a spec then start it" — the spec *is* the
deliverable, and the session ends when `openspec validate --strict` passes on it.

- **A Student session is owner-invoked, never self-invoked.** An agent may not read the
  `## NOW` block, decide the next task looks easy, and land code. The board names what is
  next; the owner names *when someone builds it*. If you believe a spec is ready to
  implement, say so in one line and stop.
- **A Scholar session is still self-invocable** — evidence is never blocked. When a spec
  would otherwise rest on confident vibes, go read the source and write the READINGS entry
  first, in the same session, before the spec text.
- **Repairing a spec is Teacher work, not implementation.** Fixing an `INVALID` proposal,
  reconciling a drifted `tasks.md` against shipped code, or splitting an oversized change
  are all in-lane and need no owner invocation.
- **The exemption is the record itself.** Ledger ticks, `## NOW` advances, `session.log`
  lines, archive notes, and doctrine edits to `CLAUDE.md`/`FACTORY.md` are always allowed —
  they are how a spec-only session ends cleanly. They are not "implementation".

**Why:** measured 2026-08-02, one `flutter run --release -d senik` cost **990.3s of Xcode
build** before a single line could be judged. When the verification loop is that expensive,
the cheapest thing an agent can produce is a spec precise enough that the build is spent
once, on the right thing. Speculative implementation now costs more than it saves.

A session is exactly one of three lanes. Mixing them is how specs acquire implementation
bias and implementations acquire scope.

- **Scholar session** — study reference code, docs, and tools → write entries in
  `docs/manual/READINGS.md`. No opinions without a source. No spec text. No implementation.
  Dispatched whenever a design decision would otherwise rest on confident vibes.
- **Teacher session** — brainstorm → converge → write ONE spec as an OpenSpec change
  (proposal, design, tasks). Zero implementation code. Every non-obvious claim cites a
  READINGS entry. Output is a new change under `openspec/changes/`.
- **Student session** — implement exactly one approved spec. If the spec is ambiguous,
  stop and flag it. Never improvise around a spec — ambiguity is a bug in the spec,
  fixed there, never patched around in code.

A spec must be self-contained: implementable by a model that never saw the originating
conversation. Three roles answer to this, never mixed:

| Role | Output | Gate |
|------|--------|------|
| Scholar | `READINGS.md` entries | source cited |
| Teacher | one OpenSpec change (proposal + design + tasks) | `openspec --strict` |
| Student | code that ticks the tasks | `verify.sh` green |

## Session start — do this before anything else

0. Identify your session type (Scholar / Teacher / Student). Read `docs/manual/FACTORY.md`
   if this is your first session or if the operating model has changed.
1. Run `./status.sh`, then `./verify.sh --quick` if anything will be edited.
2. Read root `ROADMAP.md` → **`## NOW`** block. It names the ONE active change and the next
   unticked task. That is your work; do not re-derive priorities from the 30+ open changes.
3. Open that change's `tasks.md`; execute exactly the next unticked task per
   `openspec/AGENTS.md` (binary truth, ledger rule).
4. Tick the box AND advance the `## NOW` block **in the same commit** that lands the work.
5. Append one line to `docs/manual/session.log`:
   `YYYY-MM-DDThh:mm+TZ <role> <change-name> <summary of what happened>`
6. Only the owner reorders the queue. If a task is owner-gated, stop and surface it — then
   work the parallel-allowed track named in the NOW block, nothing else.

## Canonical stack — LOCKED

| Concern | Ruling | Notes |
| --- | --- | --- |
| Canonical backend | **Appwrite** (open-source, self-hostable) — **locked going forward** | Decided 2026-07-05 after grilling; **re-affirmed 2026-11-29** against the ranked loss function, live vendor pricing and ease-of-support review. Supersedes Convex and Firebase/Firestore. Cloud **Start from $10/mo**, never Free. Full ruling: "Backend decision record" below. Spec: `openspec/changes/migrate-canonical-backend-to-appwrite`. Phase H done (`phase-h-hardening`); Phase 0 provisioning and Phase M device proof are NEXT, owner-gated. |
| Local source of truth | **Drift / SQLite** stays canonical on-device | The backend is a shadow copy until each entity's reconcile is verified. Video bytes stay on **Google Drive** (pointers only in the backend). |
| Sync model | **Record-level LWW + tombstones**, plus a **dirty-guard** | While a record's editing machine is dirty, inbound realtime updates are held and applied only on save/discard — keystrokes are never clobbered mid-edit (align-cross-client-foundations D6). |
| User model | **Private per-user sync** | Any Google sign-in gets an isolated space on their own Drive quota; local-only users keep working untouched; owner (senik456) is just user #1. No cross-user sharing. |
| Flutter state architecture | **`Machine<S,E>`** (zero-dep sealed-class framework) | `lib/core/state_machines/machine.dart`, wired into production screens. It IS this codebase's TCA-equivalent. Do not replace it. |
| **Product surface (ranked #1)** | **Flutter Web** — the released consumer app | Decided 2026-07-08, hierarchy re-affirmed 2026-07-29. Same codebase as mobile; Drift on WASM/OPFS; platform gaps degrade visibly. Spec: `openspec/changes/add-web-first-release-and-monetization`. **This is the product.** When the two surfaces compete for effort or diverge in behavior, Flutter wins by default. |
| **Dev surface (ranked #2)** | **Next.js 15** (React) + **XState v5** — owner-only privileged utility | In-repo `web-mirror/`. Owner-facing system-of-record, authoring studio, and **privileged test harness**: it can reach data and force states the consumer app deliberately cannot, which is exactly why it is kept. Each web machine mirrors its Flutter counterpart 1:1 (same states/events/guards, different runtime). It is a tool for building the product, never a second product. |
| Distribution & monetization | **Web-first private release**; invite codes bind entitlement + config cohort; offerings **$4.20–$9.99 USD** (web merchant-of-record; StoreKit IAP on iOS later); iOS → Android follow after web soak | Decided 2026-07-08. Remote config first (Appwrite Phase 1R); Shorebird code-push deferred/flagged. GUIDE.md + monotonic versioning + CHANGELOG are release-blocking hygiene. |
| Design tokens | **`docs/design/TOKENS.md`** is the single source | `lib/core/design/*.dart` and web `tokens.css` both conform. Conformance is a review-checklist item; codegen deferred until a third consumer. Grid: 8pt base / 4pt half-step. Type: Inter. |
| Product atom model | **move → combo → set**; beats/counts are pre-planned metadata on the atoms | The moat is this opinionated composition (combo = move-after-move; beat grid rides `count`). Every feature composes from these atoms — decided 2026-07-08. |
| **Layout doctrine** | **Stacked viewport: one frame, four bands** — every screen is the same frame with different filling | Decided 2026-07-29. Bands 1/2/4 (safe area · 72pt header · 56pt nav) are identical on every screen and never move; only the content band varies, so content's first pixel is always at safe-top + 80. Enforced by `AppScreen`, not convention: a screen building its own `Scaffold`/`AppBar`/`SliverAppBar` is a review violation. 8pt block grid / 4pt baseline, 24pt gutter, 720pt reading clamp, one scroll axis per screen. **Parent-child constraint contract:** constraints go down, size goes up — content widgets receive `BoxConstraints` from the frame and never read `MediaQuery` directly; mobile-first means constraint-first (breakpoints are constraint values, not viewport queries). Tokens: `AppLayout` (`lib/core/design/layout.dart`); rules + migration ledger: `docs/design/TOKENS.md` → Layout & Grid; hard-lint rules: `FACTORY.md` → Screen consistency (stacked-papers doctrine). |
| **Face Law** | **Six checkable rules — chrome essentialism stated so a diff answers yes/no** | Decided 2026-07-30, specced 2026-08-02. (1) **One frame** — every screen is `AppScreen`; a raw `Scaffold`/`AppBar`/`SliverAppBar` under `lib/features/` fails the gate, not review. (2) **One primary action per content band** — a second one demotes or the surface splits. (3) **Monochrome carries, colour marks state** — colour is a signal, never decoration. (4) **A control shows its value** — a chrome control that renders only its noun where a current value exists is a violation. (5) **A new chrome control displaces one** — or the change ledger says why the count grew; control count is countable from the diff. (6) **Density from tokens only** — chrome dimensions resolve from `AppLayout`/TOKENS.md, never a literal. Adjectival guidance ("clean", "minimal") is banned from the doctrine: it is not answerable. Spec: `enforce-face-law-conformance`. |
| Motion doctrine | **Two families only: Fluid + Morph**, composed from `AppMotion` tokens | Fluid = opacity/translation on productive curves (default); Morph = shape/layout continuity on `springGentle`. Raw curve/duration literals are review violations. Spec: `redesign-visual-first-experience`. |
| Interface language | **Visual-first**: chrome communicates through visual anchors; text is for input + settings | Decided 2026-07-08. Spec: `redesign-visual-first-experience` (media-grid membership, 3 view modes, review WYSIWYG). |
| **Functional visual** | **The working visual is the primary deliverable — present it, don't narrate it** | Decided 2026-08-10. A feature is not done when it compiles; it is done when the owner can *see* it working and judge the look. Build → present the running surface (web preview / screenshot / artifact) → iterate on the visual. Code that ships with no one having seen it is unfinished. **Craft bar:** the visual quality a design lead (Ivan Zhao / Notion) would sign off — intentional spacing, restrained color, composited motion, nothing placeholder. Demo-grade facade is a defect, not a milestone. |
| Icon system | **`AppIcon` enum + swappable `IconPack`** via `AppIconPackTheme` + `AppIconView` | Raw `Icons.*` / `CupertinoIcons.*` under `lib/` (outside `icons.dart` definition) is a review violation. Enforced by `icon_conformance_test.dart`. 78 semantic names, 2 packs (material, lucide). Spec: `add-icon-system-and-packs`. |
| Color system | **`AppColorRole` (17 roles) + swappable `ColorPack`**, axes ordered `pack → brightness → accessibility overlay` with **the overlay last and winning** | A raw `AppColors.*` read under `lib/` outside the **definition layer** is a review violation. Enforced by `color_conformance_test.dart`, whose allowlist admits only files that *define* what a role resolves to — a widget never qualifies. Read `colorScheme.*` (surfaces/accent), `AppSemanticTheme.of(context)` (8 signals), `AppMediaChrome.of(context)` (surfaces dark on purpose). Packs derive weights via OKLCH, never HSL. Spec: `add-color-packs`. |
| Roadmap | **root `ROADMAP.md`** is the ONE roadmap | `docs/ROADMAP.MD` + `docs/PROGRESS.MD` were folded in and removed (2026-07-06). |

## Backend decision record — 2026-11-29

Appwrite is the canonical backend going forward, held as **backend until a documented exit** rather than a permanent vow. Six candidates were compared against the ranked loss function below and live pricing; Appwrite is the only one clearing every gate. The decisive gates are G3 — its Dart Function runtime runs `fsrs ^2.0.1` unchanged, while Node/Deno/ES5 runtimes need a port and revalidation — and G7 — every alternative discards shipped seams (`SyncBackend`, codecs, per-entity kill switches, `appwrite_account_gateway.dart`).

| Concern | Ruling | Evidence |
| --- | --- | --- |
| Plan | Cloud **Start from $10/mo**, never Free | Free allows 2 Functions against the repo's 3, freezes at limits, pauses after 1 week (`docs/appwrite-selfhost.md:78`, `https://appwrite.io/pricing.md`) |
| Backend cost | $120/yr flat through 100K MAU; Pro $25/mo = $300/yr covers 200K MAU | Start includes 100K MAU, 80GB bandwidth, 10 Functions, daily backups, budget caps |
| Media storage | BYO Drive/iCloud = $0 to us; bundled S3 ≈ $3,336/yr at 20% × 2GB of 100K MAU | B2 $6.95/TB/mo with 3x free egress (`https://www.backblaze.com/b2/cloud-storage-pricing.html`); two-plane design keeps media out of Appwrite (`docs/manual/04-sync.mdx`) |
| Exit posture | `SyncBackend` seam, codecs, kill switches, device re-backfill, `.env` endpoint swap, self-host the same open-source stack | Real lock-in is identity (Appwrite Account on web + mobile), not the database (`openspec/changes/migrate-canonical-backend-to-appwrite/design.md:61-78`) |
| Support | Managed Cloud removes the 8-item self-host checklist; Start has email support, no SLA until Enterprise | `docs/appwrite-selfhost.md`, `https://appwrite.io/pricing.md` |
| Google | Google OAuth2 is first-class (`updateOAuth2Google`: clientId, clientSecret, prompt) among 30+ providers; Flutter SDK 28.6.1 with a Dart `OAuthProvider` example. Google Drive already ships as a media provider | `https://appwrite.io/docs/partners/project/oauth`, `https://appwrite.io/docs/sdks` |
| Dev options | Dart SDK, CLI (`appwrite push`, multiple `--config-file` configs, CI mode), local self-host via Docker CLI or Kubernetes, MCP server, Terraform. Hosted dev/staging environments are **Pro + Enterprise only**, beta, 3 per project, 100-user cap — on Start use local self-host or a second project at +$5/mo | `https://appwrite.io/docs/advanced/environments`, `https://appwrite.io/docs/tooling/command-line/installation` |
| Bundled-storage gap | `S3Provider` exists but is not registered in `cloudProvidersProvider` — only icloud and gdrive are | `lib/core/sync/providers/s3_provider.dart:59`, `lib/core/providers/sync_providers.dart:60-85` |

Monetization is unchanged — the $4.20–$9.99 offering range at `CLAUDE.md:145` still stands. Cutover remains blocked by owner-gated provisioning and Phase M physical-device proof (`openspec/changes/migrate-canonical-backend-to-appwrite/tasks.md:76-86`); this ruling changes no code.

## Loss function — the ranked tiebreaker

Named 2026-07-30. This is a multi-device project built by developers. The Canonical stack
says what is legal; this says which legal option wins. **Ranked, not weighted** — a lower
term never outranks a higher one, and a design that improves term 3 by regressing term 1
is rejected without further argument.

1. **Portability.** One codebase reaches web, iOS, and Android. A solution that works on
   one surface and degrades *invisibly* on another loses to a plainer solution that
   degrades *visibly* everywhere. Platform-specific code is a cost paid per surface,
   forever — `Scene3DView`'s web guard is the shape: name the gap, render the gap.
2. **Atomicity.** The unit of work is small, reversible, and provable alone. A change that
   cannot be landed, gated, and reverted by itself is the wrong size — this is the ledger
   rule stated as a preference rather than as a prohibition.
3. **Compile speed.** The edit→result loop is the factory's throughput; every second on it
   is paid once per iteration for the life of the project. Web is the default dev surface
   because it is the fastest (`flutter build web --release`: 41s compile, measured
   2026-07-30) and because the widget-preview harness runs there. Reach for a simulator to
   answer a question web cannot, not by default.

   **`--release` on a physical device is a distribution act, never a dev loop** (ruled
   2026-08-02). Measured: `flutter run --release -d senik` = **990.3s Xcode build**, 24×
   the web loop. Debug on device is JIT and incremental; release recompiles the Dart AOT
   snapshot, every pod, and a dSYM each time. If a question needs a device, run debug or
   profile; if it needs release, that is `scripts/distribute.sh ios-ipa` and it is
   owner-gated. **The dominant cost is Firebase**: 26 of 55 root pods
   (`FirebaseFirestore` → `abseil` + `gRPC-C++`/`gRPC-Core` + `BoringSSL-GRPC` +
   `leveldb-library` + `nanopb`) are a C++ source tree that recompiles cold, for a backend
   `main.dart` itself annotates as *legacy — superseded by Appwrite*. Excision is specced:
   `openspec/changes/excise-firebase-and-restore-compile-speed`.
4. **GPU-bound animation.** Motion belongs on the compositor, not the CPU. Prefer
   transform/opacity under a `RepaintBoundary`; animate with `AnimatedBuilder`/listenables
   rather than `setState` on an ancestor; never drive layout per frame. An animation that
   rebuilds a subtree every tick is a defect even when it looks correct — the loss shows up
   on the weakest device, which is never the one it was authored on.

**Local dev machine (this checkout).** iPhone 17 Pro on the **iOS 26.2** runtime is the only
installed simulator, deliberately — disk is the scarce resource here, so a second runtime is
not kept. iOS compile proof without a simulator remains `scripts/distribute.sh ios-nosign`.

## Non-goals — do NOT build these

- **E2EE** — server-derived FSRS (Dart Appwrite Function) and web-studio rendering need
  server-readable plaintext. Posture is transport + secrets hygiene + per-user document
  permissions, not end-to-end encryption.
- **Temporal / any durable-workflow engine** — idempotent LWW ops, cursors with rollback
  (Phase H), the upload spool, and Appwrite Functions already cover durability.
- **CRDTs** — single-user private spaces; LWW is sufficient (re-affirmed rejected).
- **Shared/collaborative state** (crews, coaches, cross-user sharing) — deferred entirely.

## Security posture (transport + secrets hygiene)

- TLS everywhere; Appwrite at-rest encryption accepted as-is.
- Mobile: OAuth/session tokens in platform secure storage (`flutter_secure_storage` / Keychain),
  never `SharedPreferences`.
- Web: Appwrite session via **httpOnly cookies**; no tokens in `localStorage`.
- Google Drive scope minimized to file-level (`drive.file`) already in use; no broad `drive` scope.
- `.env` conventions carry cloud + self-host keys; keys are never committed.

## Docs layout

| Path | Purpose |
| --- | --- |
| `docs/manual/` | Engineering manual (12-chapter MDX, docs ledger) |
| `docs/design/TOKENS.md` | Single source for design tokens |
| `docs/*runbook*.md`, `docs/web-deploy.md`, `docs/appwrite-*.md`, `docs/phase-m-runbook.md` | Operational runbooks (sync, deploy, provisioning) |
| `docs/data-update-playbook.md` | Smooth schema/app update playbook: forward migrations, action history, projections, ghost states |
| `docs/VISION.MD`, `docs/PRD.md`, `docs/TECHSTACK.MD`, `docs/CHANGELOG.md` | Product docs |
| `docs/architecture.md`, `docs/hyperdata-ledger.md`, `docs/stale-tests-post-redesign.md` | Technical reference |

## Distribution and update scriptability

Distribution must be runnable from one command, with the same binary-truth posture as code
work. The root entry point is `scripts/distribute.sh`:

| Command | Purpose |
| --- | --- |
| `scripts/distribute.sh web` | full gate, then `flutter build web --release` |
| `scripts/distribute.sh android-aab` | full gate, then Play-ready Android App Bundle |
| `scripts/distribute.sh android-apk` | full gate, then sideloadable Android APK |
| `scripts/distribute.sh ios-nosign` | full gate, then iOS release compile without signing |
| `scripts/distribute.sh ios-ipa` | full gate, then signed iOS IPA; owner signing required |
| `scripts/distribute.sh all --quick` | quick edit-loop gate, then web + Android AAB + unsigned iOS compile |

The script passes the monotonic `pubspec.yaml` build number into each Flutter build. iOS
distribution remains owner-gated because signing, provisioning profiles, and App Store
credentials are external state. Android signing follows the normal Flutter/Gradle project
configuration.

## Archive convention

Archived OpenSpec changes live in a single location: **`openspec/changes/archive/`** — never `openspec/archive/`. Each archived change is a dated directory (prefixed `YYYY-MM-DD-`) containing the full change artifact set, or a standalone `.md` file for single-artifact changes.

## Ledger rule (same-commit ticking)

A change's `tasks.md` checkboxes MUST be ticked in the **same commit** that lands the
corresponding work. A pending change whose tasks materially contradict shipped code is a
review violation to reconcile before new work builds on it. (This rule was introduced by
`align-cross-client-foundations`; the 0/51-vs-shipped drift in `state-machine-crud` is the
canonical example it fixed.)

## Queue doctrine — decide once, in the repo, not in chat

Introduced 2026-07-29. A session must be able to start working within a minute, without
re-litigating the queue. Everything below is already decided; do not re-open it.

- **A verdict on the board is not a request for your opinion.** `./status.sh --queue`
  classifies every change. `WIP`/`QUEUED`/`ACTIVE` need nothing from you. Work the `## NOW`
  block and stop reading the board.
- **`INVALID` does not block work.** It means the change predates the current openspec
  proposal template. It blocks *archiving*, not implementing. **Repair it when it becomes
  active**, never in bulk — a bulk retrofit is a day of edits that ships nothing.
- **A triage decision is written down, not remembered.** Put `reviewed: YYYY-MM-DD` (with a
  one-line verdict) or `exempt` in the change's `.triage` file and the board stops asking.
  A decision that lives only in a transcript will be re-asked every session forever — that
  is the whole failure this doctrine exists to end.
- **Agent-unclosable tasks never sit in a parent change.** Anything needing a physical
  device, owner credentials, or a hosting console goes to `owner-verification-passes` at
  the moment it is written. The parent then archives as implementation-complete. Never let
  a change be permanently unfinishable because one task is addressed to a different actor.
- **Ticked ≠ shipped.** `verify.sh` proves the suite, not semantics. When you touch a change
  whose ticks look wrong, reconcile *that* change's ledger as part of your task. Do not open
  a repo-wide ticked-but-unshipped audit; it is unbounded and blocks real work.
- **Archive with a reason or not at all.** Every archived change gets a dated note saying why
  (see `openspec/changes/archive/2026-07-29-ARCHIVE-NOTE.md`). Silent deletion destroys the
  record of what was already decided.

## Supersession rule — a ruling must retire the work it kills

Introduced 2026-07-29 after a triage found six changes (~57 open tasks) proposing a
Phoenix/BEAM/Gleam backend, protobuf transport, and CRDTs — every one of them already
dead by the locked Appwrite ruling and the Non-goals block, but still sitting in the
active queue 89 days later because the supersession was never written down.

- **Locking a ruling and retiring the work it kills happen in the SAME commit.** A
  Canonical-stack row that contradicts a queued change is drift, and drift is invisible:
  `verify.sh` strict-checks only the ACTIVE change, so a superseded change can rot
  indefinitely without a single gate going red.
- **Supersession is recorded, never assumed.** "Everyone knows we moved to Appwrite" is
  not a record. The archive note is the record; a chat message is not.
- **Retire the contradicted half, keep the surviving half.** These changes are rarely
  wholly dead. `add-provenance-ledger-and-beam-ingestion-contract` had a shipped local
  diagnostics half and a dead BEAM half; `add-self-healing-video-reliability-runtime`
  sat in the same cluster but has no BEAM dependency at all and stays active. Archiving
  by cluster instead of by claim throws away live work.
- **A parked change still costs.** Every triage re-reads it, every queue count includes
  it, and every fresh session must re-derive why it is not being worked. Park it in the
  archive with a reason, not in the queue with silence.

Canonical example: `openspec/changes/archive/2026-07-29-ARCHIVE-NOTE.md`.

## Capture rule — an ask never lives only in chat

Introduced 2026-07-28 after a session took an owner's "do ALL of it", silently
re-narrowed to one track, and left eight design asks existing nowhere but the
transcript. The budget ceiling was the real constraint; dropping the record was not.

- **Owner scope answers are binding. You may sequence them; you may not shed them.**
  Choosing what to build *first* is an agent call. Choosing what to build *at all*
  is not. If you pick one track out of several, say so before the work, not after.
- **Capture before you build.** The moment an ask arrives, it goes into the queue —
  an OpenSpec change, or a task appended to the active one — in the *same* session,
  before any implementation starts. A one-line stub in `tasks.md` is a valid capture;
  an unwritten intention is not. Budget pressure is the argument *for* capturing
  early, never the excuse for skipping it.
- **Running out of budget is normal; losing the ask is the defect.** Ending a session
  with work unstarted but fully recorded is a clean stop. Ending it with work
  unstarted and unrecorded means the next session cannot even know what was asked.
- **Report against the ask, not against what you did.** Close every session by
  listing each thing the owner asked for as done / not done, in their words. A
  summary that only narrates completed work hides the gap it should surface.

This is the `## NOW` discipline applied to inbound scope: the board is the memory,
the transcript is not.

## Context budget — 200k ceiling, hand off before it

Introduced 2026-07-29. A session that runs out of context mid-task loses everything it
learned that it did not write down. The ceiling is not the problem; arriving at it with
findings still in the transcript is.

- **Budget 200k tokens per session and plan the landing, not just the takeoff.** Reserve
  the last stretch for writing findings into the ledger — capture is the deliverable that
  survives, code that is not ticked and not described is not.
- **Write the finding when you have it, not when you are done.** A ruled-out hypothesis is
  a finding: record what you proved *false* and how, so the next session does not re-run
  the same experiment. `1.0.6` in `add-web-first-release-and-monetization` is the shape —
  ruled out, next step, standing suspects, in that order.
- **Do not fan agents out to buy context.** A subagent returns a summary, not the file, and
  the handoff costs more than the search saved. See **Effort Budget**.
- **Reproduce narrowly.** One temporary test that prints the real error beats reading five
  files to guess it. Delete the temporary test in the same session that wrote it.
- **A diagnostic that truncates its own evidence is the first bug to fix.** Before chasing
  a failure, check the failure is being reported in full — a gate or error surface that
  clips the causing statement wastes every session that reads it.
- **Close with a written handoff, always.** Last action of a session: the ledger tick, the
  `## NOW` advance, and the `session.log` line. If the budget is gone, those three still
  happen — stop the work, not the record.

## Agentic-agnostic factory — model-agnostic build system

Introduced 2026-07-30. The factory produces the same output regardless of which LLM
executes a session. The model proposes text; the grammar (openspec --strict, analyzer,
tests, conformance gates) decides whether it survives. The only stochastic process is
individual character generation — token sampling. Everything else is deterministic:
file I/O, script execution, gate results, ledger ticks.

- **Records ARE the context.** A fresh session reads files, not history. The condensation
  target: 200k ceiling → 150k effective (records carry the state) → 100k (primeable
  bundles via `scripts/docs_bundle`). Each reading entry, standing bar, and conformance
  test removes one degree of freedom from the stochastic step.
- **Discrete stochastic processes.** The build loop is: read file → parse → interpret
  spec → generate code (stochastic) → compile → test → gate → tick ledger. The
  stochastic step is bounded by spec (what), manual (how), and gate (whether).
- **Handoff caps enforce decomposition.** Spec→implementation: 500 tokens. Implementation→
  review: 1000. Audit→decision: 500. Session→record: 200. A cap that needs three screens
  is a bad task — re-split at the spec level.
- **Screen consistency becomes hard-lint, not review.** The stacked-papers doctrine
  (FACTORY.md → Screen consistency) states that every screen is interchangeable paper in
  an identical frame; the gate that proves it is specced, not shipped
  (`enforce-face-law-conformance` 2.1). Conformance tests, not aesthetic judgment, are
  what will prove consistency — 26 feature files still build a raw `Scaffold`.
  Parent-child constraint flow (Flutter's layout pipeline) is the mechanical basis:
  constraints go down, size goes up, the frame reads the viewport, content never does.

## Crew protocol — multi-agent tandem (A, B, C)

Introduced 2026-07-30. Within any session type (Scholar/Teacher/Student), three agents may
share the work. The supervisor reads the output — never the conversation. Every character
carries cost; nothing is written that does not survive to disk.

**The supervisor starts here.** Open this section, read `session.log` (last 5 lines), read
the active change's `tasks.md` checked/unchecked state, then `git log --oneline -5`. The
board (`./status.sh`) is the supervisor's instrument — the same binary-truth gate agents
use. If the board disagrees with a claim, the board wins.

### Lanes — non-overlapping, composable

| Agent | Title | Output | Gate |
|-------|-------|--------|------|
| **A** | Architect | task breakdown, handoff notes, ledger update, conflict ruling | `tasks.md` ticks match what shipped |
| **B** | Executor | production code + tests that prove it | each task: `verify.sh --quick` green |
| **C** | Auditor | gate report listing what IS and IS NOT proven | report filed before A's commit |

- **A writes the plan.** Interprets the spec, names the leverage, splits work into
  bounded units, assigns B or C. A never writes production code and never runs the
  gate — A reads the output and judges completeness.
- **B writes the code.** Implements exactly the spec A interpreted. Flags ambiguity to
  A, never to the supervisor. B never writes spec text, never reviews A or C.
- **C writes the gap.** Runs `verify.sh`, checks ledger integrity (tick ↔ commit match),
  reads the diff for unstated assumptions and edge cases. C's report is the question
  "what is NOT proven?" answered in full. C never writes production code.

### Communication — files only, no chat

```
A writes tasks.md → B reads tasks.md → B writes code + test
B flags ambiguity in tasks.md → A resolves in tasks.md → B continues
C runs verify.sh → C writes finding in tasks.md → A reads finding → A decides
```

- **B and C never talk to each other.** A is the hub. If B and C disagree, A decides.
- **All findings land in tasks.md.** A finding that exists only in a conversation does
  not exist. Supervisor reads tasks.md, not transcript.
- **A conflict that A cannot resolve is filed in tasks.md with both positions stated
  and marked `owner-gated`.** Never resolved by majority vote.

### Token economy — per-handoff caps

| Handoff | Hard cap | If exceeded |
|---------|----------|-------------|
| A → B (task assignment) | 500 tokens | Task is too large — split it |
| B → A (code handoff) | 1000 tokens | Abridge to diff summary + gate result |
| C → A (audit report) | 500 tokens | Abridge to findings + NOT PROVEN list |
| A → supervisor (ledger) | 200 tokens | One-line per tick, one per remaining |

- A cap that fits one screen is a good task. A cap that needs three screens is a bad
  task — re-split at the spec level, not the implementation level.
- **The cap is the constraint that teaches decomposition.** If the handoff cannot fit,
  the unit is wrong, not the limit.

### Gate discipline — C is the gatekeeper

1. B writes code and proves it with `verify.sh --quick`.
2. C runs `verify.sh` (full), reads diff, reads B's test assertions.
3. C writes a report in `tasks.md`:

   ```
   **PROVEN:** gate green, assertion X covers requirement Y
   **NOT PROVEN:** edge case Z (untriggerable from UI), owner visual review,
   live sync on device
   ```

4. A reads C's report. If A accepts, A commits and updates `## NOW` and `session.log`.
5. If C finds a real defect, A tasks B to fix it — C re-verifies the fix.

### Staff-level patterns — judgment over mechanics

These are not junior heuristics. They are the difference between a session that ships
and one that churns:

- **Name the leverage before you lift.** A starts by stating what unblocks the most
  downstream work. If the answer is "nothing, this is parallel", state that. If it is
  "fixing this test lets B work without flake", that is the first task.
- **What is NOT proven is the deliverable.** C's report is not a summary of what
  passed. It is a list of what was not tested, not verified, not reviewed. A green
  gate with an honest NOT PROVEN list is worth more than a green gate that implies
  completeness.
- **Invert the problem.** Before writing code, ask "what would make this fail?" and
  write the test that proves it doesn't. If the test is hard to write, the design is
  hard to test — fix the design, not the test.
- **Surgical minimalism is not optional.** Every line of code that does not prove a
  requirement is waste. Every paragraph that does not refute a hypothesis or record a
  decision is noise. B writes nothing that does not tick a box. A writes nothing that
  does not advance the `## NOW` block.
- **The system must survive the loss of any transcript.** If the conversation ends,
  the supervisor must be able to continue from disk alone. If they cannot, the handoff
  was incomplete.
- **Cost awareness is architectural.** Every token spent on self-narration,
  meta-commentary, or speculation is a token not spent on evidence. If a model spends
  200 tokens explaining what it will do next, it has already lost. Write the finding;
  the "I will now" paragraph is waste.

### Why three, not two

- A alone cannot audit its own work (confirmation bias).
- B + C without A has no arbiter, no plan, no decomposition.
- A + B without C has no gate, no edge-case scan, no NOT PROVEN discipline.
- A + C without B is architecture without execution.

This is the minimal set that covers plan → execute → verify with independent
perspectives. A supervisor reading the outputs of A/B/C should understand the
state of play from files alone, in under 60 seconds.

## Model Orchestration & Limits

- **Fable 5:** Restricted strictly to **planning, scoping, and orchestration**. Never use Fable 5 as a heavy execution agent (to prevent API spend limit blowouts).
- **Gemini / Opus 5:** Use for heavy execution, multi-file refactoring, spawning parallel sub-agent fleets, and running cumulative test gates.

## Service Discoverability & Convention

To ensure services are easily discoverable and to prevent monolithic dependency files, all services MUST follow this structural convention:
1. **File Location:** Core services live in `lib/core/services/` (or their respective domain folder).
2. **Provider Colocation:** The Riverpod provider for a service (e.g., `final myServiceProvider = Provider(...)`) MUST be defined at the bottom of the exact same file as the service class itself.
3. **No Feature-Scattering:** Do not hide core service providers inside `lib/features/*/providers/` (like the misplaced `achievementServiceProvider`).
4. **Deprecate the Monolith:** Stop appending new providers to the massive 600+ line `lib/core/providers.dart`. Colocate them instead.

## Feature colocation — where code goes

Introduced 2026-09-04 (colocation migration). The codebase is **feature-first**:
every feature owns all of its code in one folder under `lib/features/<feature>/`.
A contributor should never have to hunt across `core/`, `models/`, and three
different feature folders to change one screen.

### The layout

```
lib/features/<feature>/
  screens/      # top-level route widgets (one file per route)
  widgets/      # feature-internal components (dumb, dispatch intents)
  providers/    # Riverpod providers for this feature ONLY
  state/        # state machines (Machine<S,E>), blocs, events, state
  domain/       # feature-owned data types, enums, invariants
```

Not every feature needs every subfolder — use only what the feature actually
has. A small feature may be a single `foo_screen.dart`. A large one (see
`features/moves/`) fills all five. **The rule is colocation, not depth.**

### The decision tree — "where does this new code go?"

1. **Does it serve exactly one feature?** → it lives in that feature's folder,
   in the matching subfolder. A `MoveDetail` caption widget →
   `features/moves/widgets/`. A combo domain type → `features/combos/domain/`.
2. **Is it imported by 3+ unrelated features with no domain concept of its own?**
   → `lib/core/` (design, platform, database infra, sync engine, nav
   primitives, pure utils). If you can name the feature it serves, it does NOT
   qualify.
3. **Is it a Riverpod provider?** → colocate it in the SAME file as the thing
   it provides (service file, or the feature's `providers/` folder). Never append
   to the `lib/core/providers.dart` monolith.
4. **Is it a truly cross-cutting UI primitive (button, dialog, nav shell)?**
   → `lib/shared/widgets/`. Prove 3+ unrelated features use it first.

### What stays in `lib/core/`

`core/` is the **kernel**, not a dumping ground. It holds only:
- `design/` — tokens, color roles, icons, theme (the design system)
- `platform/` — native/web/io abstractions
- `database/` — Drift DB, tables, DAOs (infra, not domain)
- `sync/` — sync engine: backends, codecs, transport
- `navigation/` — `AppScreen`, bands, morph page, route observer
- `utils/` — pure functions (clock, time format, diagnostics)

If a `core/` file is feature-specific, it is a straggler — move it to its feature.

### Tests colocate

A test lives next to the code it tests:
`features/moves/state/move_detail/machine_test.dart`. The `test/` mirror is
being folded into `lib/` co-location; until then, mirror the `lib/` feature path
under `test/`.

### Why

Contribution friction was the defect: a programmer opening the repo could not
tell where to put code or where a feature's logic actually lived. Colocation
makes the data→state→UI pipeline visible inside one folder, matches the
XState/Effect.ts compositional speed the product needs, and keeps `core/` a
thin, honest kernel. A feature you can't find in one folder is a feature you
can't change safely.

## Where to look

- **Backlog / sequencing:** root `ROADMAP.md` → "Backlog — OpenSpec change order (D8)".
- **Design tokens:** `docs/design/TOKENS.md`.
- **OpenSpec conventions:** `openspec/AGENTS.md`. Drive non-trivial work through `openspec/`.
- **Engineering manual:** `docs/manual/index.mdx` — 12-chapter reference (state, data, sync, testing, review checklist). Docs-ledger drift check: `scripts/docs_ledger_check`.
- **Brownfield constraint:** late-stage production with real users + data — additive over
  invasive, never delete/orphan user state, migrations one-way and tested, verify on a real
  build before claiming done.

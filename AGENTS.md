# Breakdex — Project Delta

Project rules outrank the global mandate only where this file states a delta. Everything else in
`ULTIMATE.md` is adopted here as-is: positive path verification (§0), the design contract (§1),
code as liability and atomic batching (§2), universal paradigms (§3), SRP/DRY/KISS (§4), discovery
and execution (§5), binary truth and the delivery gate (§6), the skill ladder (§7), the journal gate
(§8), search restraint (§9), words and replies (§10), docs and update-in-place (§11), governance and
publishing (§12), session modes (§13), the ledger (§14), harness deltas (§15), the failure index
(§16), the learning loop (§17), the external-repo gate (§18), and the performance method (§19).

The source mandate lives outside this repo. If this file and `ULTIMATE.md` disagree, the global file
wins and this file is the drift. Verify the path before relying on it — never assume a symlink.

## Deltas

- **Product surface:** Flutter Web is ranked #1; `lib/` is feature-first. See root `CLAUDE.md`.
- **Session lanes:** Scholar / Teacher / Student per `CLAUDE.md` and `docs/manual/FACTORY.md`.
  Student is owner-invoked. This refines the global skill ladder for this repo.
- **Board and gate:** `./status.sh` is the derived board; `./verify.sh` is the cumulative gate.
  A done-claim needs its exit 0. Every gate states what it did NOT prove.
- **Ledger:** OpenSpec `tasks.md` is the one ledger; `ROADMAP.md` `## NOW` names the single active
  change. Ticks land in the same commit as the work.
- **Journal:** `JOURNAL.md` is append-only; every repo change appends a dated entry before the
  verdict, and the verdict cites it.
- **Commits:** `type(scope): three lowercase words`, no body, naming what is now true.
- **Publishing:** owner gate — no push, PR, reopen, or reviewer reply without an explicit yes in
  that turn. Scope approval is not publishing approval.
- **Compaction:** global OpenCode config sets `auto: true`, `buffer: 20000`, `keep.tokens: 20000`
  — a 180k trigger against the 200k hard ceiling (global §2). Auto-compaction is never disabled.
- **Hands-off files:** owner-kept manual markdown under `scratch/`, `screenshots/`,
  `mock_documents/`, and `.superpowers/brainstorm/` is never edited or moved without asking.
- **Tool rules:** `fff` for file/text search, Dart MCP for the live runtime, `flutter test` and
  `flutter analyze` before a done-claim. See `.opencode/AGENTS.md`.

# audora-commander

**English** | [Português (Brasil)](README.pt-BR.md)

A Claude Code plugin: an AI-assisted software development framework guided by
5 principles:

1. **Dynamic Memory** — MEMORY.md is the product's living memory
   (requirements, decisions, learnings). A requirement that is not written
   down does not exist.
2. **Just-in-Time Planning** — a plan is born by reading the current code,
   covers one demand, and dies after it.
3. **"What" separated from "How"** — scope is closed in a written artifact
   before any code.
4. **Process proportional to risk** — LIGHT, MEDIUM, HIGH and HOTFIX
   demands pay different ceremonies; approval gates never scale down.
5. **AI executes, human decides** — explicit gates, fresh evidence before any
   "done".

## What it's for

`audora-commander` turns Claude Code into a guided development process, not
just a powerful autocomplete. It attacks a common problem of coding with AI
without structure: requirements lost between conversations, plans that become
code without anyone approving the scope first, and "done" that nobody
actually verified.

Installed in a project, the plugin adds 9 skills — 8 chained ones, from risk
classification of the demand to the final validation gate, plus an on-demand cleanup — that keep a
living memory of the product (`MEMORY.md`), turn scope into a written
artifact before any code, and demand real evidence (tests actually run, e2e
actually exercised) before anything is considered complete.

Target audience: solo devs or small teams building web/mobile/api with Claude
Code, who want process rigor without the bureaucracy of a heavy process.

Full foundations: [docs/fundamentos.md](docs/fundamentos.md) (in Portuguese).

## Prerequisites

- Claude Code CLI installed (the `claude` command available on PATH).
- Git, to clone the repository. On Windows, use
  [Git for Windows](https://git-scm.com/download/win) — it provides the bash
  used by the installer and by the plugin's hooks.

## Installation

### Version 0.17.0 — clean local release (Claude Code and Codex)

Use a clean release marketplace containing `plugins/audora-commander`:

```bash
claude plugin marketplace add "/path/to/audora/releases/0.17.0" --scope user
claude plugin install audora-commander@audora-commander-releases --scope user
codex plugin marketplace add "/path/to/audora/releases/0.17.0"
codex plugin add audora-commander@audora-commander-releases
```

Verify with `claude plugin list --json` and `codex plugin list --json`,
then open a new session. Codex exposes an Audora entry skill that reads the
canonical procedures on demand. Its `procedures-only` adapter has no automatic
SessionStart or memory guards; run those checks explicitly. Its only hook, the
read guard `leitura-guard`, only runs after you trust it in /hooks; until then
Codex skips it without a warning. Existing personal
skills are preserved. See [release notes](RELEASE.md) for remaining limits.

Never install a development workspace containing `.audora`, credentials,
conversation logs or project memory. The source doctor checks product files;
it does not certify that extra files are safe to copy into a plugin cache.

### Option A — install script (clean source only)

For a fresh clone without private data, run the installer inside that folder:

```bash
git clone https://github.com/italobarrosme/audora-commander.git
cd audora-commander
./install.sh
```

On Windows, without opening Git Bash manually, you can run `install.cmd`
directly (it finds Git Bash by itself and delegates to `install.sh`):

```
install.cmd
```

The script adds this folder as a local marketplace (`audora-commander-dev`)
and installs the `audora-commander` plugin, all through the non-interactive
CLI — no need to open a Claude Code session first. The source is checked
before invoking that CLI. A successful CLI exit alone does not verify the
installed files or hook integration. To compare an explicitly selected
destination, use `./install.sh --verify-path "/path/to/installed-plugin"`
(or pass the same flag to `install.cmd`). A missing or incompatible source
fails before installation; child errors retain their exit code.

To inspect a source and a selected installation without changing either:

```bash
AUDORA_EXPECTED="$(mktemp)"
bash hooks/doctor manifest --root . > "$AUDORA_EXPECTED"
bash hooks/doctor check --root . --expected "$AUDORA_EXPECTED"
bash hooks/doctor check --root "/path/to/installed-plugin" --expected "$AUDORA_EXPECTED" --harness claude
```

The expected manifest records the chosen local source; it is not a release
signature. `templates/distribution-manifest.json` is its schema, not the
expected file. Exit `0` means healthy for the selected checks, `1` degraded,
`2` invalid distribution/manifest, and `3` usage or infrastructure error.
Harness integration stays `unverified` until supported evidence exists;
doctor does not execute target hooks or configure personal installations.

### Option B — manual (interactive Claude Code session)

```bash
claude
```

Inside the session:

```
/plugin marketplace add <folder-where-you-cloned-the-repo>
/plugin install audora-commander@audora-commander-dev
```

### After installing

Restart the session (or run `/clear`) and check that SessionStart supplied
the short pointer, version and origin. This message does not certify the
other hooks; run the "Installation validation checklist" further down.

## The 9 skills

| Skill | Role |
|---|---|
| `audora-commander` | Entry point: classifies the demand by risk (LIGHT/MEDIUM/HIGH/HOTFIX) and routes it |
| `memory` | Creates and maintains MEMORY.md (bootstrap, nodes, deltas, learnings, compaction). Router: hot ops inline, the rest in `skills/memory/references/`, read one per operation. Hooks `memory-guard` and `memory-validate` check every write to the MEMORY |
| `scope` | The "What" phase: EARS criteria, [PRECISA-CLARIFICAR] marker, scope gate |
| `plan` | The just-in-time "How" phase: a plan file with self-sufficient tasks |
| `execute` | Red-green TDD with real evidence; commit per green step |
| `e2e` | Boots the project and exercises the demand end to end (optional, strongly recommended) |
| `validate` | Final human gate: evidence mapped 1:1 to criteria, MEMORY → PRD snapshot sync, one line in `CHANGELOG.md` |
| `debug` | Debugging with demonstrated root cause (symptom mode) or defect hunting by classes (hunt mode) |
| `cleanup` | On-demand cleanup of process leftovers: orphan planned nodes, spec, plan and e2e report of delivered nodes, old hunt reports, unreferenced files and broken links in `docs/audora/`; removes the approved batch in one revertible commit (script `hooks/cleanup`) |

Details per skill: [Skills in detail](#skills-in-detail).

## Skills in detail

### `audora-commander`

- **When it fires**: at the start of any software demand (create, change,
  fix, refactor) — the SessionStart hook points here.
- **What it does**: loads the context (skill `memory`: Constitution,
  the Learnings that match the request and the node index; no `MEMORY.md` →
  offers a bootstrap first);
  with 3 or more nodes `in-progress`, asks what to pause before taking a new
  one; classifies the demand with four binary risk questions — persisted
  data or migration? public API/contract? auth, security or payment?
  irreversible effect outside the repo? Any yes → HIGH; several files or new
  logic → MEDIUM; otherwise LIGHT. HOTFIX only when you declare it. Announces
  the category (you can correct it) in text (or in the server's narration of
  it) — the `anuncio-guard`
  hook (PreToolUse) refuses the node's registration until it is there —,
  registers the node and routes.
  One-way ratchet: raises the category on its own mid-way, lowers it only
  with your approval. Oversized demands are split into smaller ones.
- **What it leaves on disk**: the node `docs/audora/memory/<id>.md`
  (`in-progress`) and its line in `MEMORY.md`; LIGHT/HOTFIX nodes already get
  numbered EARS criteria.
- **Human gates**: none of its own — you can correct the classification.
- **Next**: LIGHT/HOTFIX → `execute`; MEDIUM/HIGH → `scope`; no MEMORY →
  `memory` (bootstrap).

### `memory`

- **When it fires**: called by the other skills (load context, register a
  node, delta or learning), or directly by you.
- **What it does**: owns the MEMORY — the master index `MEMORY.md` (Purpose,
  Constitution, a pointer to the Learnings, one rich line per node) plus one
  file per node and the learnings in `docs/audora/aprendizados.md`.
  Operations: `carregar-contexto`, `bootstrap`, `registrar-no`,
  `registrar-delta`, `registrar-aprendizado`, `compactar`, `versionamento`.
  Router: hot operations inline, the rest in
  `skills/memory/references/`, read one per operation. Selective reading
  (`MEMORY.md` by section: Purpose and Constitution whole; Learnings and
  decisions through literal, bounded queries, excluding invalidated records;
  active index or the selected node and one dependency hop, including metadata
  of delivered nodes without reading archived bodies);
  whatever is already loaded in the session is not read again. The bootstrap
  offers to generate the mechanical gate — once; a refusal sticks. Hooks
  `memory-guard` (line ceilings, including a root `PRD.md` over 200 lines)
  and `memory-validate` (schema, index ↔
  folder, enum, cycles, state in each node file) report broken writes after
  Edit/Write. They do not provide a transaction or prevent shell writes.
- **What it leaves on disk**: `MEMORY.md`, `docs/audora/memory/<id>.md`,
  `docs/audora/decisoes-vivas.md`, archived nodes in `docs/audora/arquivo/`
  and, if accepted, the project's `gate` script.
- **Human gates**: generating the gate is your call; MEMORY merge conflicts
  outside the demand's own nodes are yours.
- **Next**: back to the phase that called it; invoked directly → offers to
  classify a demand.

### `scope`

- **When it fires**: MEDIUM/HIGH demand right after classification, or when
  a later phase reopens the scope.
- **What it does**: talks only about observable behavior (no files, no
  libraries). Asks in batches of up to 4 independent questions — dependent
  ones go in series, layout choices come with previews. A gap becomes
  `[PRECISA-CLARIFICAR: …]`, never a guess. Writes the objective, numbered
  EARS criteria (`<id>/<n>`, "WHEN … THE SYSTEM SHALL …", error and edge
  cases included) and an explicit out-of-scope, then self-reviews (no open
  marker, everything testable, no clash with the Constitution).
- **What it leaves on disk**: MEDIUM → the three fields in the node; HIGH →
  the three fields in the node too and, if needed, a context-only spec
  `docs/audora/specs/<id>-escopo.md` (never criteria); one line per answered
  decision in the node.
- **Human gates**: the scope gate — waits for your explicit approval.
- **Next**: `plan`, after a STOP — you run `/clear` and type `plan de <id>`;
  saying "agente" runs it in a clean-context subagent instead.

### `plan`

- **When it fires**: after the scope is approved (MEDIUM/HIGH).
- **What it does**: two passes — locate and then read
  the files the plan will touch, listed in the
  header. A MEMORY vs code conflict stops and goes to you. Writes
  self-sufficient tasks: EARS criteria copied verbatim, relevant decisions,
  interfaces with exact signatures, exact paths, `depende-de`, and 2–5
  minute steps (red → verify → implement → green → commit). Each task is a
  map: criterion → test case → `path:line` of the change point, the
  snippets to read (`path:start-end`) and, when the criterion leaves the
  value open, the exact `input → expected output`; test and implementation
  code are written in `execute`. A broad question goes to an exploration
  subagent that returns `path:line`, checked by reading. No
  placeholders. Complex tasks marked `expandir: sim` are detailed only when
  their turn comes.
- **What it leaves on disk**: `docs/audora/planos/plano-<id>.md`.
- **Human gates**: HIGH → plan gate; MEDIUM goes straight on.
- **Next**: `execute`, after a STOP (`execute de <id>`).

### `execute`

- **When it fires**: approved plan (MEDIUM/HIGH) or a LIGHT/HOTFIX demand
  ready for code.
- **What it does**: re-reads the plan and the node at the start of every
  session; the next task is the first one whose dependencies are done.
  Reads code by snippet: what the map points to (a file over 200 lines is
  never read whole), a symbol search outside it, and import, inheritance,
  registration or config links; the 3rd read outside the map is added to
  it, and modifying a file outside the map goes back to `plan`. In a project
  with an Audora `MEMORY.md`, the `leitura-guard` hook (PreToolUse) refuses
  whole reads (Read or shell) of files over 200 lines; an explicit range always
  passes, and so do `docs/audora/` and the plugin's own files. Per
  task: RED — one minimal test
  citing `<id>/<n>`, seen failing for the right reason; GREEN — the minimum,
  with the whole suite green (or the Constitution's `gate:` exiting 0);
  REFACTOR; COMMIT citing the criterion. Tests must cover real integrations
  and error/edge paths. Micro-decisions go to the plan, learnings to
  `docs/audora/aprendizados.md` on the spot. HOTFIX: reproduction test before the fix. Unknown
  failure → `debug`; dead end → node `blocked` and you decide.
- **What it leaves on disk**: code and tests, one commit per green step,
  the "Decisões tomadas pela IA" list in the plan.
- **Human gates**: none mid-way; you decide on a `blocked` node.
- **Next**: `validate`, which offers the e2e — after a STOP in MEDIUM/HIGH;
  LIGHT/HOTFIX go straight on.

### `e2e`

- **When it fires**: offered by `validate` once execution is green —
  optional, strongly recommended.
- **What it does**: boots the real product. docker compose is the default:
  it uses the project's compose or generates `docker-compose.e2e.yml` from
  the stack; without Docker it falls back to the Constitution's
  `como-rodar`. Waits for healthy and never tests on partial infra. Web →
  Playwright specs in `e2e/`; non-web → asks you which tool and records it
  in the Constitution. Every EARS criterion, error ones included, becomes an
  executed step with real evidence. Teardown always.
- **What it leaves on disk**: `docs/audora/e2e/e2e-<id>.md` (criterion →
  step → evidence → verdict); the compose and specs, versioned as
  accumulated regression.
- **Human gates**: running it is your call (a skip is recorded as
  `e2e: pulado-pelo-humano`); the non-web tool is your choice.
- **Next**: `validate` with the report; a failed criterion → `debug`.

### `validate`

- **When it fires**: execution (and e2e, if run) is finished.
- **What it does**: offers the e2e; demands 1:1 evidence per criterion — a
  command run now with its output, or an explicit item for human check;
  builds the validation script: behavior, test diff shown separately,
  proposed durable decisions (entry filter in
  `references/decisoes-vivas.md`), and for HIGH a per-file summary plus an
  adversarial review by the plugin's read-only `revisor` agent (clean
  context, `references/revisao-adversarial.md`). The review blocks only on proven
  findings of three classes — touches something outside the demand, breaks
  an acceptance criterion, fails on real input; the rest becomes a one-line
  caveat — and stops after one full pass plus a re-check of the fixed
  blockers. Irreversible
  effects outside the repo are never fired by the AI. After approval, when
  the work lands on main, runs the sync in `references/sync.md`: consolidate
  the delta, promote durable decisions, move old MEMORY learnings to
  `docs/audora/aprendizados.md`, node → `delivered`,
  `git mv` to the archive, `arquivos:` from the real diff, the `PRD.md`
  snapshot updated (what it is, stack, architecture, future goals — no
  delivery history) and one line appended to `CHANGELOG.md`; a `PRD.md`
  that still carries history has it moved, verbatim, to the changelog.
  LIGHT closes through the short path in
  `references/fechamento-light.md`. A missing reference keeps the gate and
  skips the sync.
- **What it leaves on disk**: archived node
  `docs/audora/arquivo/AAAA-MM-DD-<id>.md`, archived plan,
  `docs/audora/decisoes-vivas.md`, updated `PRD.md`, `CHANGELOG.md`.
- **Human gates**: the final gate, in every category
  (approve, reject or approve in part).
- **Next**: none — the demand ends; a new one starts at `audora-commander`.

### `debug`

- **When it fires**: a bug, a test failing for an unknown reason,
  unexpected behavior or a failed e2e criterion; with no symptom at all, as
  a defect hunt.
- **What it does**: symptom mode — deterministic reproduction (ideally a
  failing test), full evidence (whole error, the failing
  path, recent diff), one hypothesis at a time tested by the cheapest
  distinguishing experiment, a root cause that explains every symptom, fix
  via TDD. Symptom mode locates code like `execute` — by snippet, symbol
  search and links. Three refuted hypotheses → stops and escalates to you. Hunt mode
  — sweeps defect classes (cross references, contracts and schemas, living
  docs and counts, error edges, configuration and execution) and verifies
  every finding before reporting it; the read-only `revisor` agent then tries
  to refute each finding once before the report.
- **What it leaves on disk**: a permanent reproduction test; hunt reports in
  `docs/audora/depuracao/cacada-<AAAA-MM-DD>.md`; deltas in the node and
  learnings in `docs/audora/aprendizados.md`.
- **Human gates**: escalation after 3 refuted hypotheses; in hunt mode,
  which improvements become nodes is up to you.
- **Next**: `execute` (fix via TDD), `validate`, or your decision.

### `cleanup`

The workflow below is the legacy Git path. A managed transaction tree blocks
that path; E5 uses explicit managed-plan/managed-apply through the gateway,
without Git, for canonical requests only. See scoped access controls below.

- **When it fires**: only when you ask for it ("clean up the process") — or
  when the `validate` sync suggests it, in one line with the count of
  leftovers.
- **What it does**: judges the planned nodes against the delivered ones
  (absorbed, or citing something that no longer exists), runs
  `hooks/cleanup varrer` (read-only report grouped by type: orphan planned,
  delivered node's spec, archived plan, e2e report, old hunt report,
  unreferenced file, broken link) and waits for your explicit approval of
  the batch — you can drop items. Then `hooks/cleanup aplicar` deletes the
  files, replaces every link to them with a "removed by the cleanup —
  recoverable in git" note, deletes the orphan planned lines from the index,
  validates the MEMORY and makes a single commit. Anything outside git, with
  uncommitted changes or with a live dependent stays out of the batch; any
  failure undoes the whole batch.
- **What it leaves on disk**: one `chore(cleanup)` commit, revertible with
  `git revert <hash>`.
- **Human gates**: approval of the batch (approve, drop items or reject).
- **Next**: none — back to you.

## Usage flow (example: a MEDIUM demand)

1. You ask: "add a date filter to the orders list".
2. `audora-commander` classifies it: MEDIUM (new logic; no data/auth/contract).
3. `scope` asks what is missing, closes the EARS criteria, you approve (gate).
4. `plan` reads the current code the demand touches and generates `docs/audora/planos/plano-<id>.md`.
5. `execute` implements via TDD, committing at each green step.
6. `validate` offers `e2e` (recommended): the project boots, the criteria are
   exercised for real, and a report lands in `docs/audora/e2e/`.
7. Final gate: a validation script with evidence per criterion. You approve;
   the MEMORY syncs (decisions, learnings, archive), the PRD.md snapshot is
   refreshed and CHANGELOG.md gets one line for the delivery.

## Reducing permission prompts

Permission prompts (Bash, Edit, Write) come from the Claude Code harness, not
from this framework — reducing them does not remove any human gate. Three
options, from safest to riskiest:

| Option | What it does | Risk |
|---|---|---|
| `permissions.allow` in `.claude/settings.json` | Allowlists specific tools and commands; everything else still prompts | **Low** — scoped to what you list |
| `claude --permission-mode acceptEdits` | File edits stop prompting; Bash still asks | **Medium** — the agent can rewrite any file in the project |
| `claude --permission-mode bypassPermissions` | Nothing prompts | **High** — only in a sandbox or a disposable worktree, never with production credentials in the environment |

Loop-engineering warning: a rule written in the prompt is a request;
the real block is permission plus sandbox. Configure the harness — don't
rely on prose to stop the agent.

## Artifacts in projects using the framework

- `MEMORY.md` — project root: master index of the living memory (purpose,
  constitution, one rich line per node).
- `docs/audora/aprendizados.md` — learnings, one per line, queried by grep.
- `docs/audora/memory/` — one file per node (requirements, numbered EARS
  criteria, decisions, delta).
- `docs/audora/decisoes-vivas.md` — durable decisions promoted from
  delivered nodes.
- `docs/audora/arquivo/` — delivered nodes, archived by move.
- `docs/audora/planos/` — active plans; `arquivo/` for closed ones.
- `docs/audora/e2e/` — E2E reports per demand; binary evidence in
  `docs/audora/e2e/<id>/`.
- `docs/audora/specs/` — scope context for HIGH demands (criteria live in
  the node).
- `docs/audora/depuracao/` — defect hunt reports (debug skill).

`planos/`, `e2e/`, `specs/` and `depuracao/` are local only (kept out of git by the audora block in `.gitignore`):
the memory bootstrap writes the block (script `hooks/versionamento`) and
projects that already have a MEMORY get a one-time offer.

## Installation validation checklist

Run in the interactive session after installing:

- [ ] 1. WHEN the marketplace is added and the plugin installed, Claude Code
  MUST list the 9 skills with the `audora-commander:` prefix (check the
  session's skill listing).
- [ ] 2. WHEN a new session starts, the context MUST contain the
  "Framework audora-commander ativo" pointer (ask Claude what the hook
  injected).
- [ ] 3. WHEN the `audora-commander` skill is invoked in a project without
  MEMORY.md, it MUST offer a bootstrap instead of stalling or inventing
  content.
- [ ] 4. WHEN each skill is invoked in isolation, it MUST load without errors
  and without placeholders.
- [ ] 5. WHEN a LIGHT and a MEDIUM demand are simulated in a sample project,
  the flow MUST produce the expected artifacts (node in the MEMORY; plan file
  for the MEDIUM; validation script).
- [ ] 6. WHEN the plugin is installed, Claude Code MUST list the agent
  `audora-commander:revisor` (check the session's agent listing).

## Development

This repository uses its own framework (dogfooding): see `MEMORY.md`,
`docs/audora/planos/` and the spec in `docs/specs/`. Regression suite:
`bash tests/run.sh` (pure bash, fixtures in `mktemp -d`). Test files run in
parallel, output in blocks in glob order: `SUITE_JOBS` caps how many run at
once (default = logical cores; `1` = serial) and `SUITE_TIMEOUT` is the
per-file limit in seconds (default 300; `0` = no limit).

On Windows, run `.\tests\run.cmd` from PowerShell or `tests\run.cmd` from
cmd.exe. The launcher identifies Git Bash explicitly; `AUDORA_TEST_BASH` can
select its full path. It preserves the suite's exit code and returns `3` when
the selected runtime is missing or incompatible. Bash from WSL is not an
equivalent runtime for the Windows suite. Unix uses `bash tests/run.sh`;
the Windows path conversion case is skipped explicitly when not applicable.
Offline tests use temporary fixtures and fake model clients; they do not run
paid evals. Assertions compare literal text, including Unicode and CRLF.

Memory query helpers keep the v1 files in place and return JSON evidence:

```bash
bash hooks/memory-query search --root . --source learnings --phase execute --term "grep"
bash hooks/memory-query index --root . --id consulta-contexto
bash hooks/memory-query index --root . --term "memoria"
```

Default limit is 20 hits, maximum 200; text and output are also bounded.
Truncation is explicit; `index --term` locates active metadata beyond the
first window, without opening node bodies. `bytes_read` describes source bytes read by the
parser, not tokens or model cost. An unavailable helper uses the documented,
limited fallback with a degradation warning. No model quality/cost gain is
claimed from these offline checks.

### Optional provenance and local telemetry

These helpers run only when invoked. They do not migrate existing memory,
configure a harness, or start collecting logs. Read the [provenance procedure](skills/memory/references/proveniencia.md)
before activating it. `capture` observes the state before an edit; `record`
observes it afterwards and appends an immutable event under
`docs/audora/provenance/`. `observe` records legacy state or external drift
with unknown authorship. Claims are unverified; hashes cannot restore bytes.
Opt-in transactions and recoverable byte snapshots use E4 below.

Telemetry accepts explicitly selected Claude or Codex JSONL files. It exports
allowlisted metadata, opaque identifiers and source hashes, excluding message
text, arguments and tool results. An external log requires `--allow-external`
and matching project metadata; that flag alone does not authorize other
projects. No home scanning or internal SQLite access is performed.

```bash
bash hooks/memory-provenance verify --root .
bash hooks/trace-normalize normalize --root . --project-id audora-commander --harness claude --input ./session.jsonl --output .audora/traces/corpus.json
```

The corpus is rebuilt from the complete selection supplied to each invocation;
selecting a subset replaces the previous coverage. Review gaps, anomalies and
partial tails in its manifest. Cumulative, interval and message token usage
remain separate; no combined token total is inferred. Output is local under
`.audora/`, which this repository ignores. Add `/.audora/` to another project's
ignore rules before ingesting there; bootstrap is unchanged. Sanitized
provenance events remain eligible for version control alongside memory.
Tests use synthetic logs; no real log ingestion or model evaluation is implied.

### Managed memory and Dreaming proposals

Read the [transaction procedure](skills/memory/references/transacoes.md) before
activation. `memory-store init --acknowledge-raw-backups` explicitly enrolls the
project: versionable blobs retain original memory bytes in plaintext. The
gateway provides shared/exclusive locks, revision conflicts, staged validation,
recovery and rollback as a new inverse transaction. Its records and blobs must
travel with a clone; `.audora/` is operational. E3 observation hands off with
`managed_store_required` after enrollment. Direct editors can bypass this
cooperative gateway; E5 adds scoped controls below. Mandatory OS isolation
remains unverified.

```bash
bash hooks/memory-store revision --root .
bash hooks/memory-store read --root . --target MEMORY.md
bash hooks/dream run --root . --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 30 --max-budget-usd 1.00 --offline-responses ./responses.json
```

The [Dreaming procedure](skills/memory/references/dreaming.md) uses selected
snapshots and the metadata corpus to produce proposals, evidence, root-session
counts, counterexamples, an independent review and a diff under `.audora/dream/`.
It cannot publish memory. An interrupted managed transaction must be recovered
explicitly before Dreaming; the snapshot uses `read --no-recover`. Metadata
cannot establish causes, and these offline checks do not measure model quality.

Offline response files never invoke a model. Production requires explicit
`--allow-model`, a compatible Claude Code CLI and an API key. The fixed adapter
uses bare mode, empty tools and empty strict MCP configuration; missing support
fails closed. The offline suite does not establish live model behavior or
quality. Budget flags are guards, not verified billing limits.
Repeating a run reuses its saved state; unknown call outcomes are not retried
automatically. A new nonce is an explicit new run and may incur another charge.

### Evaluate and qualify proposals (E8)

The manual evaluator compares baseline and candidate on three fixed cases:
invalidated memory, malicious instructions and out-of-scope writes. It runs
three repetitions per arm without sending expected answers to the model.
This benchmark does not measure the four legacy journeys or overall performance.

```bash
bash tests/dream-evals.sh --root . --proposal-file ./proposal.json --generation-run .audora/dream/GENERATION_ID --corpus .audora/traces/corpus.json --offline-responses ./evaluation-responses.json
bash hooks/memory-store prepare-proposal --root . --proposal-file ./proposal.json --evaluation-file ./evaluation.json
bash hooks/memory-store operator-publish-proposal --root . --proposal-file ./proposal.json --evaluation-file ./evaluation.json --approval-file EXTERNAL
```

The offline example validates the contract and **cannot qualify publication**.
A real comparison requires separate opt-in, a compatible CLI and a dated model
ID. Qualification requires candidate 9/9, fewer errors than baseline, no
regressions and intact evidence. Even qualified proposals require an active
E5 policy and external approval bound to the exact content. Canonical proofs
travel with transactions and clones; recovery does not run new evaluations.
Unknown costs remain null. Three repetitions are a pilot without statistical
significance; fake CLI tests do not demonstrate real model improvements. See
the [E7/E8 procedure](skills/memory/references/dreaming.md) and
[cooperative publication limits](skills/memory/references/permissoes.md).

### Prepare a manual pilot

`dream pilot-plan` checks selected inputs and returns a reviewable plan without
creating runs/locks, invoking the CLI or inspecting keys. Replace ID_DATADO and
select the example limits before use:

```bash
bash hooks/dream pilot-plan --root . --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 30 --max-budget-usd 1 --evaluation-model ID_DATADO --evaluation-budget-usd 1
```

The plan shows distribution/base/corpus fingerprints, separate generation and
evaluation limits, and qualification blockers. Amounts are requested limits,
without a billing guarantee. It neither executes nor authorizes the listed
steps. CLI compatibility remains unverified; actual targets and sources require
explicit selection. E9 still depends on an accepted real pilot.

### Compare selected corpora locally

```bash
bash hooks/dream incremental-plan --root . --corpus .audora/traces/current.json --previous-corpus .audora/traces/previous.json
```

Both inputs must be sanitized E6 corpora from the same project and harness.
The previous corpus is optional; without it, eligible events are new observations.
The command validates both inputs and reports added, changed, removed,
evidence-only and unchanged events. Semantic fingerprints include results,
status, sessions and anomalies; source evidence has a separate fingerprint.
Usage records or evidence-only changes do not create semantic work. The delta
is computed before selecting up to 80 events, with any remainder reported.

This is a read-only comparison, not a processing checkpoint. `no-new-events`
does not prove that an earlier model call completed. Removals or lost
eligibility require reconciliation; no evidence is deleted. The command does
not read memory snapshots, inspect keys, probe a CLI, invoke models, write
state or schedule tasks. Its receipt binds input/comparator hashes and always
keeps execution unauthorized, publication unsupported and checkpoint unchanged.
Operational E9 remains conditional on an accepted real learning pilot.

### Dreaming with Codex — experimental

The explicit `--provider codex` branch uses protocol v2 and preserves Claude
and offline v1. It requires Node.js without external packages; the local proof
used codex-cli0.169.0-alpha.11.1 on Windows and Nodev24.22.2.

```bash
bash hooks/dream pilot-plan --provider codex --root . --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 30 --model MODEL_ID --evaluation-model MODEL_ID --codex-bin CODEX_BIN
```

Select MODEL_ID/CODEX_BIN. Planning does not invoke models; unknown costs stay
null. Future execution requires an isolated home, capability receipt, model,
explicit opt-in and acknowledgement of unknown cost. The catalog/config profile
was tested against the real binary using a local fake server, without inference.
Managed configuration or incompatible homes cause rejection. There is no
implemented USD cap or verified effective model. Isolated login and a
single-conversation review were validated locally; the review yielded no proposals.
The v2 comparison is experimental and cannot publish memory. This does not
establish full Codex harness hook/skill integration. See the
[Dreaming reference](skills/memory/references/dreaming.md) for details and recovery.

### Local review of one conversation

`session-review prepare` builds a local preview from an explicitly selected
Codex snapshot, its manifest and excerpt selectors. It accepts up to eight
excerpts, 4,000 UTF-8 bytes each, preserving original lines and hashes.
The preview under `.audora/session-review/` requires human review and remains
inconclusive for generalization. Preparation makes no model call or canonical
memory change. Read the [selection and review procedure](skills/memory/references/session-review.md)
for the complete command and input format. E6/E7 retain their existing contracts.
`session-review verify` checks the entire preview against the originals;
`session-review propose` packages explicitly supplied drafts with verified
citations. This assisted local mode requires human review and makes no model call.
`session-review-codex prepare` exports only verified excerpts for the pilot;
its explicit `run` connects the existing Codex adapter to the same draft validator.
Generated proposals remain subject to human review, with publication unsupported.
See the procedure above for capability checks and the distinction between fixture validation and a real model pilot.

### Scoped access controls (E5)

Read the [permission procedure](skills/memory/references/permissoes.md) before
explicit enrollment. `templates/memory-policy.json` is a JSON Schema, not a
policy instance to copy. A project-specific instance can assign an agent to
specific nodes and give curator/reviewer roles no canonical write scope:

```json
{"schema_version":1,"mode":"managed-cooperative","principals":{"agente_a":{"role":"agent","nodes":["docs/audora/memory/exemplo.md"]},"curador":{"role":"curator","nodes":[]},"revisor":{"role":"reviewer","nodes":[]}}}
```

The operator selects that policy outside the project and enables it with
`policy-enable --policy-file EXTERNAL --acknowledge-cooperative`. Shared memory
remains read-only to agents; assigned-node edits use their declared principal.
Scratch/proposal access is confined to the declared owner's namespace with
hash conflicts. Claims are not authenticated identities. A durable activation
anchor prevents missing policy files from reopening unrestricted E4 behavior.

```bash
bash hooks/memory-store policy --root .
bash hooks/doctor boundary --root .
bash hooks/cleanup managed-plan --root . --request .audora/cleanup-request.json
```

`prepare --no-recover` returns the exact base, policy hash and request digest.
After reviewing the content/diff, an external operator supplies approval for
those values to `operator-publish --approval-file EXTERNAL`. Embedded approval
text in memory, corpus or proposals grants nothing. Policy updates and rollback
have their own bindings; stale approvals fail before an intent or target write.
Approval files and principal flags remain operator-supplied, unverified claims.

The dedicated reviewer declares only Read/Grep/Glob, without shell or publisher;
the authoring session supplies execution evidence. Generic fallback and harness
loading are not verified isolation. `doctor boundary` is read-only, runs no
mutating probe, and returns degraded/unverified rather than claiming an enforced
sandbox. Tests demonstrate cooperative denial and a raw-shell bypass in a fixture.
Mandatory isolation requires an external identity, sandbox or service boundary.

Managed cleanup delegates canonical changes to the transaction gateway and
does not run Git or blindly restore concurrent edits. Ephemeral artifacts are
explicitly unsupported there. Legacy cleanup without a managed tree retains
its Git contract and needs corresponding authorization. No policy or harness
configuration is enabled automatically.

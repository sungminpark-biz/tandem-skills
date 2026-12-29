---
name: team
description: >-
  Vertex-saving agent team workflow for Antigravity CLI (agy) in Orca IDE: the Neon coordinator plans the
  product, designs for parallel execution, verifies and decides; read-only Claude Opus 5.6 reviewers
  (`run-agent.sh`, Claude subscription) review every design and diff, with a second risk-lens reviewer for
  money, auth and data; Claude Sonnet 5.6 Orca workers write the code; Hydrogen `team-survey` explorers
  survey broad codebases. Gemini takes over a Claude role only when Claude can't run or the user asks for
  Vertex only. Feature: preflight -> survey ->
  product plan (when users see the change) -> design doc (partitioned into parallel units when disjoint) ->
  independent review -> user approval -> parallel Orca workers implement -> streaming code review +
  ponytail-review -> conditional whole-diff review + full suites -> report. Founded services build milestones with parallel slice fan-out (`foundation.md`).
  One feature or milestone per conversation.
  Triggers: "/team", "team", "/team foundation", "/team M3" (a milestone or slice), "design then have a
  worker implement it", "work as a team", "design the whole service from scratch",
  "re-check what /team built". Trivial edits (1-2 files) don't need a team - just do them. If agy
  summarized your earlier turns during a /team run, re-read this file once before the next step (not
  again until the next summary), and in a milestone run re-read its foundation.md. In a /team run Orca
  workers write the code, not you, unless the user says to.
---

# /team — Neon coordinates and designs; Claude Opus reviews; Claude Sonnet builds; Hydrogen surveys

Write to the user in their language (Korean if they write Korean), including template headings when
talking to the user; this file, its templates, Orca notices and agent results being in English changes
nothing. Write every helper prompt (survey, reviewers) and worker spec in the user's language and ask for
the answer in it, keeping machine-checked headings such as `## Verdict:` as written: English results are
what pull the replies into English.

Let `<RUN_AGENT>` be `<directory of this SKILL.md>/run-agent.sh` (`~/.gemini/config/skills/team/run-agent.sh`).

## Route
- A request to re-check or re-review work this skill already reported ("check it thoroughly")
  → Run Feature step 6 Round 1 with fresh `team-reviewer` runs via `<RUN_AGENT>`: a feature on
  `claude-opus-5-6-high` with template C (+ parallel `claude-opus-5-6-xhigh` risk-lens reviewer with separate
  `*-risk-req.md` when risky per Rules), or a milestone (full or partial) with `foundation.md` Build's
  whole-diff reviewers (`claude-opus-5-6-xhigh` risky area/sole reviewer, `claude-opus-5-6-high` the rest) and prompt minus its "the full suites are running" line. Always resolve any
  unchecked code paths in `## Not checked` per Rules. If Round 1 raises accepted findings, the coordinator
  runs `git add -A -- . ':!docs/design/'` (staging feature files, not a commit) and makes the fixes itself
  (no worker round; left uncommitted) so `git diff` shows only them, runs `git add -N` only on new
  untracked `??` files it created (excluding `docs/design/`), writes updated status/diff/ls-files/refs to
  `/tmp/team/<slug>/` (`git diff` = fix-only diff for `ponytail-review` and resumed Round 2; combined diff
  for Fresh-eyes Round 2 = `git diff HEAD` for a feature, or `git diff <Base>` / `git diff <RunStart>`
  without `..HEAD` for a full/partial milestone), runs `ponytail-review` on the fix diff, and immediately
  runs `git reset -q HEAD` (always unstage before returning or stopping). Run Round 2 whenever Rules: When
  Round 2 runs requires it (accepted fixes, or rebutted/deferred Criticals — unchecked paths on a clean
  `APPROVE` use Round 1 completion per Rules, not Round 2), and re-run the tests Rules: Tests names; report T.
- `/team foundation …`, a new service, or a re-founding → `foundation.md` "Found".
- `docs/design/foundation/` exists and the request names a milestone or slice → `foundation.md`
  "Milestone run". A request that changes the foundation → `foundation.md` "Change".
- Anything else → **Feature** below (in a founded repo it reads the charter, accepted decisions and
  `slices.md` first; the product plan and the design cite them and never override them).
(`foundation.md` and `run-agent.sh` are next to this file; read `foundation.md` only for those routes.)

## Model & Role Matrix

The coordinator and the surveys spend Vertex credits; reviews and code run on the user's Claude
subscription to save them.

> **Never call `invoke_subagent` in `/team`**: it picks its own Gemini model (`Model="pro"` is
> `gemini-3.1-pro-preview`). Reviewers and surveys run only through `<RUN_AGENT>`, which pins the exact
> model, gives it no tool that writes or runs commands, and refuses API-key billing for either vendor.

| Role | Runs as | Model | Gemini fallback |
| :--- | :--- | :--- | :--- |
| **Coordinator**: plan, design doc, verifying findings, `ponytail-review`, tests, gates, reports | this `agy` session | Gemini 4 Neon (`high`/`xhigh`) | — |
| **Survey** (broad tasks, ≥2 areas) | `<RUN_AGENT>` `team-survey` | `gemini-4-hydrogen-high` | — |
| **Standard review**: every design, code, whole-diff, foundation, milestone-area and re-check review | `<RUN_AGENT>` `team-reviewer` | `claude-opus-5-6-high` | `gemini-4-neon-high` |
| **Risk review**: the risk lens, risky milestone areas, launch audits | `<RUN_AGENT>` `team-reviewer` | `claude-opus-5-6-xhigh` | `gemini-4-neon-xhigh` |
| **Default worker** | Orca `worker-start` | `--agent claude --model claude-sonnet-5-6 --effort high` | `--agent antigravity --model gemini-4-hydrogen-xhigh` |
| **Hard/Risk worker**, escalations, post-integration fixes | Orca `worker-start` | `--agent claude --model claude-sonnet-5-6 --effort xhigh` | `--agent antigravity --model gemini-4-neon-xhigh` |

Below, `sonnet-high` and `sonnet-xhigh` stand for the two workers' flags.

**Hard/Risk bar (per unit/slice, never forced onto safe siblings) → `sonnet-xhigh`:**
1. Triggers the **Risk rule**: money/billing, auth/permissions, or — except before launch — migrations
   that change or drop existing or customer data (plus any extra risk area named by `foundation.md`).
2. Touches non-trivial concurrency/locks, distributed state machines, idempotency/retry queues, or
   cryptographic/security boundaries.

**Escalation** within the round limits: a `sonnet-high` worker whose review or test fix fails or stalls →
`sonnet-xhigh`; a fallback `gemini-4-hydrogen-xhigh` → `sonnet-xhigh` (Claude still out, or a Vertex-only run: `gemini-4-neon-xhigh`).
`sonnet-xhigh` is the last automatic step: if it fails too (a review: once Rules: Rounds says stop), stop and let the user pick an Opus worker
(`--agent claude --model claude-opus-5-6 --effort high`, Neon reviews on Vertex), a `gemini-4-neon-xhigh`
worker (Vertex), or stopping there. If the picked one fails, stop and report. Never move to Vertex on
quality grounds without that answer.

**Gemini fallback.** Use the last column only when:
- the user names or picks a Gemini worker ("implement with agy", "agy로 구현") → the workers only;
- the user names an Opus worker → every review round of its code (no model reviews its own);
- the user asks for Vertex only ("Vertex만 써") → every Claude role, for this run;
- Preflight prints `CLAUDE_UNAVAILABLE` → every Claude role, until the user says Claude is back;
- `<RUN_AGENT>` exits 75 (login, usage limit, timeout) → that review, with the same prompt file (a resumed
  Round 2: a Fresh-eyes prompt instead; after a timeout set `TEAM_AGENT_TIMEOUT_SEC=1800`). Exit 1 → run it
  on Claude once more; exit 1 again → the same fallback;
- `worker-read` shows a Claude worker stopped on a login or usage-limit message, or can't start for that reason →
  `orca orchestration worker-stop --dispatch <dispatch_id> --json` (exit 1: not proven stopped → don't
  start another in that worktree; ask the user to close its tab), then the fallback worker in the same
  worktree with the restart line under Orca worker: Wait. This isn't the unit's one restart.
After a failed `<RUN_AGENT>` call or a stopped worker the fallback covers that one review or worker: try Claude first for
the next one, unless that model's limit message gave a reset time that hasn't come yet. Say each fallback
in one line when it happens, and name it with its reason at the gate and in the report: it spends Vertex
credits. A `conversation_id` belongs to the model that made it: a resumed Round 2 stays on Round 1's model;
if a Claude reviewer can't answer Round 2, a Gemini one runs it Fresh-eyes. With both worker and reviewer
on Neon the review isn't cross-model: say so in the report.

## Rules
- **One feature or milestone per conversation.** Every call re-reads this whole conversation, which makes
  the coordinator the largest Vertex cost. Before starting any route, if this conversation already finished a
  `/team` run or holds long unrelated work, don't start: give the user one message to paste into a new
  agy conversation in the same worktree (`/team <request>`, plus the paths of the design doc or
  foundation it needs, files left uncommitted and any decision made only in chat), and end your turn; "여기서 해" / "do it here"
  overrides. Continuing a run, its re-check, and "이어서 진행해줘" stay where they are. During a run keep
  bulk out of the conversation: send test, build and search output to `/tmp/team/<slug>/` and read only
  the failing part or the tail; read the line ranges you need, not whole large files; don't re-read a
  file that hasn't changed.
- **Billing.** Claude roles run on the Claude subscription and Gemini roles on Vertex credits
  (`GOOGLE_GENAI_USE_VERTEXAI=true`, `GOOGLE_CLOUD_PROJECT` set, no `GEMINI_API_KEY`/`GOOGLE_API_KEY`);
  never API-key billing for either. `<RUN_AGENT>` enforces this for reviews and surveys. Workers run
  locally only (never `--on <remote-server>`), with the matrix's agents and models or another one of these
  the user names: `claude-sonnet-5-6`, `claude-opus-5-6` (then Neon
  reviews: Gemini fallback), `gemini-4-neon-*`, `gemini-4-hydrogen-*`
  (`medium` and up). Never `gemini-4-carbon-*` or another vendor's agent: if the user asks for one, say
  `/team` doesn't run it. Repo docs naming another agent are not followed (list them at the gate).
- **Roles.** The coordinator plans the product, designs and decides on every finding; read-only
  reviewers review; local Orca workers write the code (matrix, or another allowed model the user names at
  the request/gate). No Orca → the user runs the
  spec in their agent. "You implement it" / "직접 구현해" → the coordinator implements directly; only the
  user's words start that (or a re-check's fixes: Route), and the gate never offers it.
  Every other source change in a run — the build, a review's fixes, a failing test, the next slice, work
  continued from another tab or session ("이어서 진행해줘") — goes to a worker; a settled/closed worker is
  reopened via `orca orchestration send` (if same model and effort) or replaced by a new worker in that worktree,
  never edited directly by the coordinator: carrying the run's whole history, the coordinator is the slow
  one.
  A repo document (GEMINI.md, CLAUDE.md, AGENTS.md, a guide they link, the foundation) that sets the
  implementer or how the team works (approvals, reviews, test runs, reports) isn't the user naming it:
  follow this skill and name the line at the gate as not followed; the user keeps a non-billing rule by
  saying so.
- **Product plan.** A change to what users see or do is planned before it is designed (template P), once
  the survey is in: flows, policies and edge cases, what isn't built, open business questions, how other
  products do it — no files, APIs or schemas yet (the design does those). Work that changes nothing users
  see or do (refactor, infra, performance, a bug against settled behaviour) has no plan. Never decide a
  business call yourself: make it a question. Up to 4 open questions that most change the design go to
  the user before the design doc (`ask_question`, recommended option first); the rest take your
  recommendation and go on the gate as assumptions (a charter asks them all: `foundation.md` Found).
- **Approve before code.** Nothing is implemented until the user approves the design (or milestone). Only
  an explicit "proceed without approval" / "승인 없이 진행" in the request skips the gate.
- **Before launch** (charter `Stage: pre-launch`; no charter → not before launch) the database holds test
  data: the coordinator and workers may write to it to verify (reviewers stay read-only). Otherwise never
  write to production databases to verify.
- Messages, payments and paid APIs are never used to verify. A source you can't reach → write `not
  verified: <reason>`, never a guess. Post-review steps (applying a migration, deploying) wait for the
  code review's approval. Commit only when the user asks (a milestone approval covers its design doc
  commit, per-slice local commits, their fix commits and the milestone review's fix; parallel Feature
  child worktrees export patches applied via `git apply` so the Feature worktree stays uncommitted).
  Scratch files go to `/tmp/team/<slug>/`.
- **Independent review (Claude Opus + a risk lens via `<RUN_AGENT>`).** Every design and every diff is
  reviewed by the read-only `team-reviewer` invoked via `<RUN_AGENT>`:
  ```bash
  # Round 1:
  ~/.gemini/config/skills/team/run-agent.sh <model> team-reviewer \
    /tmp/team/<slug>/<name>-req.md /tmp/team/<slug>/<name>-r1.json
  # Round 2 (reuses the conversation and its cache; run it from the same folder as Round 1):
  ~/.gemini/config/skills/team/run-agent.sh <model> team-reviewer \
    /tmp/team/<slug>/<name>-r2-req.md /tmp/team/<slug>/<name>-r2.json <conversation_id>
  ```
  - **Every standard code/design review** — design reviews, Step 6 feature unit and slice code reviews
    (template C), conditional integrated whole-diff reviews, foundation reviews, milestone-area
    whole-diff reviews, and re-checks — uses **`claude-opus-5-6-high`** (never downgrade a reviewer
    below it or its matrix fallback).
  - A **risk reviewer** — a second parallel `<RUN_AGENT>` call on **`claude-opus-5-6-xhigh`** scoped
    explicitly to a **dedicated risk lens** (money/double-processing/accounting invariants,
    auth/permissions/tenancy bypass, irreversible data loss or migration rollback,
    concurrency/locks/idempotency, secrets and external-service exposure) — joins in the same turn
    (`WaitMsBeforeAsync: 500` when running ≥2 commands in parallel) on both design review and code review
    for money, auth/permissions, every foundation review, and — except before launch — migrations that
    change or drop existing data and customer data; a project's foundation may name more. **Parallel
    risk-lens format**: whenever `claude-opus-5-6-xhigh` runs alongside `claude-opus-5-6-high`, write a
    separate `/tmp/team/<slug>/<name>-risk-req.md` with routine non-risk template sections **pre-removed**
    (so it aligns cleanly with `team-reviewer`'s "in full" rule and never duplicates `claude-opus-5-6-high`):
    for design/foundation/change (R), include only risk-lens criteria plus `## Critical (evidence
    required)`, `## Missing`, `## Ambiguous (questions)`, `## Not checked`, `## Verdict: needs revision |
    ready` (omit `## Cut (ponytail)` and non-risk sizing/scope checks); for code/whole-diff (C), include only
    `## Verdict: APPROVE | REQUEST_CHANGES`, risk-lens `## Break it` + risk-path `## Test check`,
    `## Required changes (file:line + 1-line code quote from diff + concrete failure)`, `## Suggestions`,
    `## Not checked` (omit routine `## Spec check`, UI/CSS, and non-risk `## Test check`). When
    `claude-opus-5-6-xhigh` runs *without* a parallel `claude-opus-5-6-high` reviewer — e.g. a risky milestone
    whole-diff area/sole reviewer or a standalone **launch risk review** (`foundation.md` Launch) — it
    runs all requested sections for that review plus the risk lens.
  - `team-reviewer` has no tool that writes files or runs commands (the Claude one can also grep and glob): before every review, write
    absolute-path file lists (`git ls-files --cached --others --exclude-standard | sed "s|^|$PWD/|"`),
    `ast-grep` (falling back to `grep -rn` for unsupported syntax/text) of the names the design or diff changes, and — for a code review — status and full diff
    (including newly created files via `git add -N`, see Step 6) into `/tmp/team/<slug>/` (rewrite updated
    diff/status/refs files before Round 2 too), and pass those paths in `<name>-req.md` (keep
    `<name>-req.md` under 200KB by referencing paths, never pasting diffs inline).
  - Every review prompt file is self-contained (paths, measured facts, the template) and ends with:
    "Review only: no edits, no DB/MCP writes, no deploys, no tests (the coordinator runs them). Stop
    after 45 tool calls (60 for a milestone design review, an integrated/milestone whole-diff review, a
    foundation review, or a launch risk review) and list what you didn't check."
  - Wait for every reviewer you started, then check each finding against the code yourself (Neon
    coordinator judgment); accept, rebut with evidence, or defer (Deferring a finding). **Unchecked code
    blocks full approval**: if `## Not checked` lists any real repo code, caller, or diff section
    (excluding environment limits such as running tests, live external APIs, or real hardware devices),
    never treat that review as a full approval — even if `## Verdict:` is `APPROVE`/`ready`:
    - If Round 1 **already requires Round 2** (`needs revision` / `REQUEST_CHANGES`, or a rebutted/deferred
      Critical/required item), carry those unchecked code paths into **Fresh-eyes Round 2** below.
    - If Round 1 returned `APPROVE`/`ready` with no open contested items: verify those exact paths directly
      yourself (if small, ≤3 functions/files), or launch **one targeted follow-up `team-reviewer`** (same
      model, Claude first if Round 1 was a one-off Gemini fallback; scoped strictly to those unchecked paths + diff) as **Round 1 completion** (does not consume
      Round 2; if it raises `REQUEST_CHANGES`/`needs revision`, fix and run Round 2 per Rules: Rounds).
    - **Termination**: if real code paths still remain in `## Not checked` after the last round or after that single
      Round 1 completion reviewer, verify ≤3 (functions/files) directly yourself and record them in Report T;
      if >3 remain, do **not** launch another reviewer — stop and report the partial review with remaining
      unchecked paths to the user.
  - **When Round 2 runs (Resumed vs Fresh-eyes)**: run Round 2 for every reviewer whose Round 1 verdict was
    `needs revision` / `REQUEST_CHANGES`, whose Critical / required item you rebutted or deferred, or whose
    reviewed scope changed in a post-Round-1 fix (accepted Suggestions, `ponytail-review`, DoD/suite fix, or
    `→ milestone fix`):
    - **Resumed Round 2** (small surgical fixes: `<100` diff lines AND `<3` files changed in the fix AND zero
      unchecked code paths in Round 1's `## Not checked`): run `<RUN_AGENT> ... <conversation_id>` with
      `Accepted: … → changed: … / Rebutted: … — evidence: … / Deferred: … — why: … / Updated files: <paths>. Re-check only what changed and answer in the same format.`
      If resuming `<conversation_id>` fails (exit 3 from Claude), run Fresh-eyes Round 2 at the same model.
    - **Fresh-eyes Round 2** (substantial fixes: `≥100` diff lines OR `≥3` files changed in the fix, OR any
      unchecked code paths in Round 1's `## Not checked`): launch a **brand-new** `<RUN_AGENT>` run at the
      same model (Claude first if Round 1 was a one-off Gemini fallback; **no** `<conversation_id>`), passing:
      - for code reviews: the **full updated combined diff** (`git diff HEAD` for features/units/slices;
        `git diff <Base>` or `git diff <RunStart>` without `..HEAD` for uncommitted milestone-end fixes or
        milestone re-checks), updated file list/refs;
      - for doc reviews (design/foundation/change, template R — where docs are untracked so `git diff HEAD` is
        empty; measure fix size on edited doc lines/files, comparing against a Round 1 snapshot if needed):
        the **full updated design/foundation/change doc path(s)** + template R + updated `ls-files`/refs;
      - plus the compact Round 1 delta (`Accepted / Rebutted / Deferred`) and Round 1's unchecked code paths
        as priority targets — instructing it to audit the whole updated doc(s) or diff afresh (within its
        assigned area on a split review) so Round 1 fixes and previously hidden or unchecked paths get
        clean-context eyes.
- **ponytail is mandatory.** The design reviewer applies its ladder to every component; `ponytail-review`
  runs on every diff. Where ponytail and these rules clash, these rules win: documents are written in full,
  gates are never skipped, the worker asks before cutting anything the design specifies.
- **Rounds**: design review ≤2; code review ≤2, or 3 as below — round 1 is the first review; round 2 is either resumed
  (small fix, zero unchecked code) or fresh-eyes on the full updated diff (substantial fix or unchecked
  code). A design review still contested or not approved after round 2 → stop and report both sides.
  - **After round 2** (code reviews; count all its reviewers' required findings together), in this order:
    1. *Stop* and report both sides: a finding needs a design change, came back after a fix, or is contested.
    2. *Put off*, milestone slices only: findings that harm nobody if left as they are (nothing in a Risk
       rule area, none of the harms under Deferring a finding), that no later slice depends on, and whose
       fixes together stay <100 diff lines and <3 files → `→ milestone fix` under `Deferred`, named in the
       report. With nothing else left the slice counts as approved: go on without asking.
    3. *Round 3*, once, without asking, for the rest: the fix is clear and there are fewer findings than
       after round 1 → the worker fixes it (stage the earlier work first, so `git diff` shows only this fix);
       the reviewers that raised it and any whose area the fix touches check it as in round 2, plus a risk
       reviewer if it newly touches a Risk rule area. Then apply 1 and 2 again.
    4. Anything else, or anything still left after round 3 → stop as in 1.
    The end-of-run whole-diff review can't put off.
  - **Open `→ milestone fix` items block production**, whichever run left them: before a deploy or a
    post-review step that reaches production, look for them (`grep -rn '→ milestone fix' docs/design/`) and
    fix them in their own fix round (reviewed like a slice, committed only in a milestone run, deleted
    from `Deferred`, not put off again). A partial run's report lists them.
  - A file the coordinator adds to a fix round counts as in scope and is committed with it; a fix in any round
    that newly touches a Risk rule area adds a risk reviewer. If a parallel sibling owns the
    file (this comes before 1–4), neither waits for the other: note the finding under `Deferred` as
    `→ milestone fix`, and once both are integrated fix it there in its own fix round, before starting
    anything else (the sibling stopped or was dropped → stop as in 1).
- **A design change after review** → revise the doc. A gate edit, a worker question or an accepted
  `ponytail-review` item that changes an interface: one review round on that change. A review finding
  that the design itself is wrong: the fix follows the revised line and the reviewer that raised it
  checks both in its round 2. A substantial change shows the gate again.
- **Deferring a finding** depends on the harm it can cause, never on slice or file boundaries ("this
  slice doesn't touch the database"). One that can lose real data (not test data) or money, do something
  that can't be undone, cut someone off, expose private data or secrets, or show a real person something
  false is never deferred: it gets its own fix round now, even outside the slice (a sibling's file: Rules:
  Rounds), and a business call in it goes to the user. Every deferral goes under `Deferred` in the design
  doc with its reason; one held for the milestone review's fix is marked `→ milestone fix`. A deferred Critical or required
  change is named in round 2 like a rebuttal; a review whose only open items are deferred counts as
  approved once its round 2 doesn't contest a deferral.
- **Parallel-first for speed (Surveys, Workers, Reviews):**
  - **Surveys**: narrow (1 area, few files) → read directly yourself. Broad (≥2 distinct areas/packages) →
    write `/tmp/team/<slug>/ls-files.txt` (`git ls-files --cached --others --exclude-standard | sed
    "s|^|$PWD/|"`) + per-area prompt files and launch parallel background `<RUN_AGENT>
    gemini-4-hydrogen-high team-survey` calls (`WaitMsBeforeAsync: 500`) in **one turn**. `team-survey`
    quotes `file:line`; the coordinator runs `search_web` itself and decides.
  - **Feature & Milestone parallel workers**:
    - **Partition whenever independent**: in Step 2 (Design Doc), split work into **Parallel Units
      (`U1..Uk`, up to 4 concurrent child worktrees for a Feature; up to 5 concurrent slices for a
      Milestone)** whenever ≥2 non-trivial units own **strictly disjoint files** (zero shared modified or
      newly created paths, and none touches `docs/design/`) and each unit compiles/passes its narrow DoD
      against `HEAD`. Keep a single worker in `--worktree current` only when the change is 1–3 files or
      tightly coupled in the same files (where child worktree `--setup run` would cost more time than
      parallel coding saves).
    - **Streaming review & integration**: never block a finished unit/slice's code review on a slower
      sibling worker — review, run narrow DoD, and integrate each unit/slice as soon as its `worker_done`
      arrives.
  - **Large diffs** (>30 files or >1,500 diff lines) get one `team-reviewer` per area in parallel (up to 3,
    `WaitMsBeforeAsync: 500`).
- **Tests: narrow per change, full once** (how often and how widely tests run is how the team works).
  - A definition of done names the tests covering the change — lint, types, and the unit, integration and
    e2e tests it touches (leave full production builds such as `next build` to the full suites unless the
    change touches build/bundler config). Each unit/slice worker runs its narrow DoD once at the end, the
    coordinator once in that unit/slice's review; a fix round re-runs only what failed and what covers the
    files it changed. A command that needs a post-review step (a migration applied) is marked
    `after <step>` and runs right after that step.
  - The full suites — every test command the project has, lint, types and build included, or `none` — are
    listed once in the design and run once by the coordinator: when all units of a feature are integrated
    and approved, or at the end of a milestone run (skipping any command the coordinator already ran and
    passed on the exact same tree with no fix or post-review step in between).
  - Repeated runs ("3 times in a row") only for a test the design notes as flaky, citing the run that
    showed it. A suite that can't run part of itself (the design proposes a filter) runs once at the end
    of a change that edits it, otherwise only with the full suites.
  - A failure in the full suites or an `after` command: a test that exists on the base commit and fails
    there too, or passes on one re-run without being touched by this work, is reported, not fixed.
    Otherwise one fix round (milestone runs: `foundation.md` Build):
    - **Feature fix round (single-unit or multi-unit)**: use this fix cycle (and repeat it for each
      further round Rules: Rounds allows): before running the fix worker in `current`,
      stage only feature files (`git add -A -- . ':!docs/design/'` so `docs/design/` stays untracked and
      unstaged `git diff` isolates the fix). Reopen the single-unit worker via `orca orchestration send`
      (or release and escalate per the matrix); for multi-unit (child worktrees removed), launch one worker in
      `--worktree current` (`sonnet-xhigh`). When the fix settles, run `git add -N` only on newly created untracked (`??`) fix files
      (excluding `docs/design/`, never deleted paths), write updated status/diff/ls-files/refs to
      `/tmp/team/<slug>/` (`git diff` = fix-only diff for `ponytail-review` and resumed Round 2;
      `git diff HEAD` = combined diff for single-unit fresh whole-diff Round 1 and any Fresh-eyes Round 2),
      run `ponytail-review` on the fix diff, then immediately run `git reset -q HEAD` (always unstage before
      returning or stopping).
      - Single-unit feature: run one fresh integrated whole-diff review (`claude-opus-5-6-high` with template
        C on `git diff HEAD` noting the fix, + parallel `claude-opus-5-6-xhigh` risk reviewer with separate
        `final-risk-req.md` per Rules: Parallel risk-lens format if risky; 60 tool-call cap); if Round 1
        returns `REQUEST_CHANGES`, repeat the fix cycle above + Round 2 per Rules: When Round 2 runs
        and Rules: Rounds.
      - Multi-unit feature: if the fix ran after the integrated whole-diff review started, run Round 2 on the
        whole-diff reviewer(s) per Rules: When Round 2 runs (resumed `<conversation_id>` on fix-only diff for
        small fixes with zero unchecked code; Fresh-eyes Round 2 on combined `git diff HEAD` otherwise); if an
        `after <step>` command failed *before* the whole-diff review started, apply the fix and unstage first,
        re-run the failed `after <step>` (and affected tests) to confirm it passes, then start the fresh
        integrated whole-diff review and full suites in parallel (Step 6 below).
      Then re-run what failed and what covers the changed files. Still failing, or stopped by Rules:
      Rounds → `git reset -q HEAD` (if staged), stop, and report both sides.
- **Preflight**, once before the survey:
  - Run `~/.gemini/config/skills/team/run-agent.sh --preflight` (verifies the Vertex env/config,
    `ponytail-review`, `team-reviewer`, `team-survey`, the Claude login, and that no variable makes Claude
    workers bill an API key or cloud project: that stops a Vertex-only run too). Any non-zero exit is an
    immediate stop. `CLAUDE_UNAVAILABLE` isn't: tell the user its reason in one line (they can log in and
    say so) and go on with the Gemini fallback. If
    `default_ui_model` in its output is Hydrogen, Neon (Medium), or `default` (unset), note it in one line
    and confirm `/model` is Gemini 4 Neon (`high`/`xhigh`; `run-agent.sh` and Orca workers pin their own
    models).
  - Check if the project uses an MCP server (e.g. Supabase/Postgres: `agy mcp list`, or the project's own
    MCP config). If a required project database MCP is disconnected or needs authentication, ask the user
    to authenticate it in `/mcp`, end your turn, and continue when they say it's done. Never work around
    a disconnected project DB MCP with guesses; if not installed or unreachable, state so once and write
    `not verified: <reason>` where it would have been used.
  - `git fetch` (failed → say so; no remote → the local default branch), then compare HEAD with the
    branch this work will merge into (`<base>`, usually `origin/<default branch>`). Behind it with
    nothing of its own (no commits `<base>` lacks, no uncommitted changes to tracked files) →
    `git switch -c <branch> --no-track <base>`; anything else stays, such as a milestone branch with
    unmerged slices. Say in one line which branch the survey reads and how far behind `<base>` it is (a
    squash-merged branch looks like its own commits: the user may say to switch).

## Feature
1. **Survey** (≤10 minutes): existing assets, call sites, measured scale from read-only sources (parallel
   `<RUN_AGENT> gemini-4-hydrogen-high team-survey` runs when broad; direct reads when narrow). If the
   design picks something new (a tool, service, library or approach), the coordinator searches today's
   options on the web (`search_web`): the model's memory has gaps even before its cutoff, so the choice
   rests on what was found, not what was recalled. Then, when users see the change, draft the product plan
   (Rules: template P) from what the survey found, and ask its open questions (`ask_question`).
2. **Design doc** `docs/design/<YYYYMMDD>-<slug>.md` (template D). Skeleton first, then fill in.
   - **Check parallel split**: if ≥2 non-trivial areas own **disjoint files** (modified and newly created
     paths alike, none touching `docs/design/`) and compile/test independently against `HEAD`, partition
     Scope into **Parallel Units `U1..Uk`** (≤4 concurrent child worktrees), assigning each unit its exact
     files, narrow DoD, and worker tier (`sonnet-high` default, `sonnet-xhigh` if
     that unit hits the Hard/Risk bar). Otherwise keep **1 unit** in `current`.
3. **Design review** (template R): write `/tmp/team/<slug>/ls-files.txt` (`git ls-files --cached --others
   --exclude-standard | sed "s|^|$PWD/|"`), `ast-grep` (or `grep -rn` fallback) of the names the design changes, and
   `/tmp/team/<slug>/design-req.md` (paths, measured facts, template R) — plus separate
   `/tmp/team/<slug>/design-risk-req.md` per Rules: Parallel risk-lens format when applicable — then run
   `<RUN_AGENT> claude-opus-5-6-high team-reviewer` (+ parallel `claude-opus-5-6-xhigh team-reviewer` with
   `WaitMsBeforeAsync: 500` if applicable) in one turn. For parallel units, the design review also verifies
   zero file overlap and independent compilability against `HEAD`. Resolve any unchecked code paths in
   `## Not checked` and run Round 2 per Rules: When Round 2 runs.
4. **Gate** (template G): show it (naming each unit's exact `agent · model · effort` and parallel layout),
   end your turn, wait.
5. **Build**:
   - **Single-unit feature**: write `/tmp/team/<slug>/spec.md` (template S), start one Orca worker in
     `--worktree current`, and **end your turn** until Orca wakes you.
   - **Parallel multi-unit feature (`U1..Uk`, ≤4 at once)**: keep `current` clean except for the untracked
     design doc `docs/design/<YYYYMMDD>-<slug>.md` (pass its absolute path in each
     `/tmp/team/<slug>/spec-<unit>.md` so child workers read it directly). Launch all ready units in **one
     turn**:
     ```bash
     orca orchestration worker-start \
       --spec-file /tmp/team/<slug>/spec-<unit-id>.md \
       --task-title "<unit-id>: <title>" \
       --worktree new-child --name <slug>-<unit-id> \
       --base-branch <current-branch> --setup run \
       --agent claude --model claude-sonnet-5-6 --effort <high | xhigh> \
       --timeout-ms 120000 --json
     ```
     Then **end your turn immediately**. The coordinator doesn't edit source meanwhile. A worker `question`
     that changes the design → revise the doc before replying (foundation-level → `foundation.md` "Change").
6. **Code review & streaming integration**: as each worker settles (`worker_done`), immediately review that
   unit in its worktree (`current` for single-unit; `<child>` path for parallel units) without waiting for
   slower sibling workers:
   - **Capture all modified AND newly created files**:
     1. Run `git -C <worktree> status --porcelain -uall > /tmp/team/<slug>/<unit>-status.txt` and verify
        every modified and untracked (`??`) file belongs strictly to that unit's Scope (for single-unit in
        `current`, ignore `docs/design/<YYYYMMDD>-<slug>.md`). Any out-of-scope file → send back to the
        worker to revert/remove before approving.
     2. Run `git -C <worktree> add -N -- <new-untracked-unit-files>` only on newly created `??` files from
        `status.txt` (excluding `docs/design/` and never passing deleted paths), then write
        `git -C <worktree> diff HEAD > /tmp/team/<slug>/<unit>-diff.patch`,
        `git -C <worktree> ls-files --cached --others --exclude-standard | sed "s|^|<worktree>/|" >
        /tmp/team/<slug>/<unit>-ls-files.txt`, and `ast-grep` (or `grep -rn` fallback) of the names the
        design or diff changes to `/tmp/team/<slug>/<unit>-refs.txt`, then immediately run
        `git -C <worktree> reset -q HEAD` so no `intent-to-add` entry lingers in the index.
   - Together in a **single parallel turn**:
     - `<RUN_AGENT> claude-opus-5-6-high team-reviewer` with template C (`WaitMsBeforeAsync: 500`, point
       to the design's sections rather than restating rules);
     - if that unit triggers the Risk rule, also start the parallel **risk reviewer** via `<RUN_AGENT>
       claude-opus-5-6-xhigh team-reviewer` with a separate `/tmp/team/<slug>/<unit>-risk-req.md` per Rules:
       Parallel risk-lens format (`WaitMsBeforeAsync: 500`);
     - inspect `<unit>-diff.patch`, apply `ponytail-review`, and re-run that unit's narrow DoD (minus
       `after <step>` commands).
   - Judge each finding and `ponytail-review` item against the code yourself (never cut validation,
     data-loss handling, or security; a failed pass is reported, never read as "lean already"). Before
     sending accepted fixes back to that unit's worker via `orca orchestration send` as "Apply review: …"
     (or to its escalation, per the matrix), stage prior unit work
     (`git -C <worktree> add -A -- . ':!docs/design/'`) so unstaged `git diff` isolates the fix. When the
     fix settles, run `git -C <worktree> add -N` only on newly created `??` fix files (excluding
     `docs/design/`), write both fix-only `git diff` (`<unit>-fix.patch` — used to measure `<100` lines /
     `<3` files, run `ponytail-review`, and feed Resumed Round 2) and combined `git diff HEAD`
     (`<unit>-diff.patch` — for Fresh-eyes Round 2) plus updated status/ls-files/refs to
     `/tmp/team/<slug>/`, then immediately run `git -C <worktree> reset -q HEAD` (also run `git -C <worktree>
     reset -q HEAD` before stopping if the fix worker fails or stalls); run Round 2 and resolve any unchecked
     code paths in `## Not checked` per Rules before approving.
   - **Atomic uncommitted integration of an approved parallel unit into `current`:**
     1. Inside `<child>`, commit **only** that unit's assigned files (`git -C <child> add -- <unit-files> &&
        git -C <child> commit -m "tmp(<unit-id>)"`) and export a binary-safe patch against `<child>`'s base
        commit: `git -C <child> diff --binary HEAD~1..HEAD > /tmp/team/<slug>/<unit-id>-apply.patch`.
     2. In `current`, verify atomically before touching any file:
        `git apply --check /tmp/team/<slug>/<unit-id>-apply.patch && git apply /tmp/team/<slug>/<unit-id>-apply.patch`
        (if `git apply --check` fails, **nothing** in `current` or `<child>` was touched — stop and report
        the overlap with `<child>` preserved!).
     3. Only after `git apply` exits `0`: release `<child>`'s worker (`orca orchestration worker-release
        --dispatch <id> --json`) and remove `<child>` (`orca worktree rm --worktree path:<child>`).
   - **Once all units are approved (and applied into `current`)**: in `current`, verify combined
     `git status --porcelain -uall`, run post-review steps (the user's: wait for their "done") and
     `after <step>` commands, then:
     - **Single-unit feature (1 unit)**: run the **full suites once** (Rules: Tests). If they pass, go
       straight to Report T (no extra review round); only a full-suite fix round triggers the fresh
       integrated whole-diff review (Rules: Tests).
     - **Multi-unit parallel feature (≥2 units integrated)**: run `git add -N` on all newly created
       untracked (`??`) files from combined `status` (excluding `docs/design/`, never deleted paths),
       write `git diff HEAD` (`final-diff.patch`), `final-ls-files.txt`, and `final-refs.txt` to
       `/tmp/team/<slug>/`, then immediately run `git reset -q HEAD`; **in one parallel turn** start the
       **full suites** AND a fresh **integrated whole-diff review** (`<RUN_AGENT> claude-opus-5-6-high
       team-reviewer`, one per area if >30 files or >1,500 diff lines — up to 3, 60 tool-call cap each — with
       template C; if any unit triggered the Risk rule, add a parallel `claude-opus-5-6-xhigh` risk reviewer
       using a separate `final-risk-req.md` per Rules: Parallel risk-lens format) plus: *"Prior unit reviews
       and passing tests are not evidence: check the combined diff afresh, especially cross-unit conflicts
       and regressions."* Resolve any unchecked code paths in `## Not checked` per Rules; if the whole-diff
       review or full suites require fixes, run the combined fix round (Rules: Tests).
7. **Report** (template T).

## Orca worker
- Resolve the Orca executable once per `orchestration` skill (`$ORCA_CLI_COMMAND` if set → `orca-dev` if
  `$ORCA_DEV_REPO_ROOT` → `orca-ide` on Linux outside Orca → `orca`; shown as `orca` below) and run
  `orca skills get orchestration` once before starting orchestration. Orca's live guide is the authority
  on command syntax; where it and this file disagree on CLI mechanics, the live guide wins (except `/team`'s
  Billing rule always holds).
- Needs a local Orca worktree: `orca worktree current --json` → `"ok": true`. Without Orca, after the gate
  give the user the spec with "ask me here" instead of `ask` and "list the modified files and the
  definition-of-done output" instead of `worker_done`; they come back for step 6.
- **Start** (one Run per feature or milestone; write spec to `/tmp/team/<slug>/spec-<id>.md` first so
  Korean text, quotes and backticks need no shell escaping):
  ```bash
  orca orchestration run-create --objective "<feature or milestone>" --json
  orca orchestration worker-start \
    --spec-file /tmp/team/<slug>/spec-<id>.md \
    --task-title "<concise title>" \
    --worktree <current | new-child> \
    --agent claude --model claude-sonnet-5-6 --effort <high | xhigh> \
    --timeout-ms 120000 --json
  # Gemini worker (no --effort, the model name carries it):
  #   --agent antigravity --model <gemini-4-hydrogen-xhigh | gemini-4-neon-xhigh>
  ```
  - Check the start receipt (`failedStage` / `residualResources` on non-zero exit → do **not** blind
    relaunch; load `orca skills get orchestration --reference references/recovery-and-cleanup.md`).
  - Not every Orca worker uses a PTY terminal: inspect worker output when needed with
    `orca orchestration worker-read --dispatch <dispatch_id> --source auto --json` (never require
    `orca terminal read --screen`).
- **Wait (Reactive Wakeup — Never Poll):**
  - After starting every ready parallel worker for the current step, **end your turn immediately** (call no
    more tools). Never run `check --wait` polling loops or watch scripts — a plain `check` consumes mail
    and prevents Orca from waking you.
  - When Orca wakes you:
    - If a wake notice explicitly names a `check` command (terminal driver or oversized message), run
      that exact command.
    - `question` → answer with `orca orchestration reply --id <message_id> --body "<answer>" --json`
      (if `stable_pane_required`, repeat with `--run <run_id> --from <coordinator_handle from
      run-create>`), revising the design doc first if the answer alters the design; then end your turn if
      waiting on running workers.
    - `escalation` with `approval` → human-only permission prompt; carry on with other ready reviews/work
      or end your turn until its closing message arrives.
    - `escalation` with `stopReason` → worker stopped without `worker_done`: read its last output
      (`worker-read`); a login or usage-limit stop → Gemini fallback above; otherwise steer it with `send`, or if
      `exited`/`lost`, start one replacement worker in that worktree (same `--agent`/`--model`/`--effort`,
      or its escalation) with
      the spec plus: "A previous worker left partial work here (`git status`, `git diff`): keep what fits
      the design, finish the rest." Max one restart per unit/slice; failed again → stop and report.
    - `worker_done` → settles that Task (never treat a reported failure outcome as completed); start its
      Step 6 review immediately even if sibling parallel workers are still running.
- **Follow-up work (Fix rounds & Sequential dependent slices):**
  - **Same model tier** (a review fix round, a test fix round, or the next dependent slice using the same
    `--agent`, `--model` and `--effort`): write `/tmp/team/<slug>/followup-<id>.md` if long and run:
    ```bash
    orca orchestration send --to dispatch:<dispatch_id> \
      --subject "<Apply review | Slice S...>" \
      --body "<instructions or path to followup file>" --json
    ```
    `send` delivers to an active worker after its turn or automatically reopens a finished/closed local
    worker as a follow-up Task preserving its conversation context, and reports back with `worker_done`.
  - **Tier change** (another agent, model or effort: across dependent slices in the milestone worktree, or an
    escalation; a worker stopped by a login or usage limit: Gemini fallback above): once the prior dispatch has settled, release it first
    (`orca orchestration worker-release --dispatch <old_dispatch_id> --json`), then run a fresh
    `worker-start` in that worktree with the new tier's flags.
- **Finish & Safety:**
  - Silence, a timeout, or `unverifiable` liveness alone never proves exit or authorizes stopping a
    worker.
  - Follow any `next` action shown by `orca orchestration worker-list --run <run_id> --json`. Release
    every settled dispatch (`orca orchestration worker-release --dispatch <dispatch_id> --json`) before
    removing its child worktree; `worker-list --run <run_id> --terminal-state reclaimable --json` must
    return none at cleanup.

## Templates
**D — design doc**
```
Goal (one paragraph) · Product plan: flows, policies and edge cases as decided, and the assumptions
(none when users don't see the change) · Foundation refs (if any) · Execution & Worker tiers: single unit
in `current` or parallel units `U1..Uk` in child worktrees (why), with each unit's exact `claude ·
claude-sonnet-5-6 · high` (default) or `· xhigh` (Hard/Risk reason) · Scope:
files to create/modify (per unit when parallel — zero overlap) · Interfaces, schemas, signatures ·
Implementation order · Definition of done: narrow commands per unit + feature change (Rules: Tests;
`after <step>` for one that needs a post-review step) · Full suites (a milestone lists them once, at its
end) · Do-not-touch · Not doing (and why) · Production steps: what it needs to work in production
(settings, secrets, schedulers, external setup), each with who and where, or none · Deferred (findings any
review left for later, each with why) — a milestone has these last two once, at its end
+ for anything new it picks: the options found today and why this one, with sources and dates
```
**R — design review request** (`<RUN_AGENT> claude-opus-5-6-high team-reviewer` + parallel `claude-opus-5-6-xhigh` risk-lens reviewer when risky, per Rules: Parallel risk-lens format)
```
Break the design; list only problems, each with evidence (file:line / behaviour / contract). Check:
files and call sites exist; signatures match the code; regressions, migrations, rollback; a row,
field, state or setting whose meaning changes: every function, screen and job that reads or writes it
is in the scope or under Not doing; definition of done runnable and no wider than the change (no full
suites, no repeats without a noted flake); worker tier per unit/slice matches the Hard/Risk bar; if split
into parallel units/slices: zero overlapping modified/created files (none touching docs/design/) and each
unit compiles/tests independently against its base; money/data: double-processing, races, state on
failure; anything the implementer would have to guess; something in the repo, or available today, already
does this (cite source and date); hand-rolled what the platform already provides (auth, queues, cron, rate
limits); ponytail ladder on every component (needed at all? reuse? stdlib? native? one line?); contradicts
the foundation; a flow or edge case the product plan or the design misses, or a rule that fails on a real
case (input → result); a production step missing.
## Critical (evidence required)  ## Missing  ## Ambiguous (questions)  ## Cut (ponytail)  ## Not checked
## Verdict: needs revision | ready
```
**C — code review format** (`<RUN_AGENT> claude-opus-5-6-high team-reviewer` + parallel `claude-opus-5-6-xhigh` risk-lens reviewer when risky, per Rules: Parallel risk-lens format)
```
## Verdict: APPROVE | REQUEST_CHANGES
## Spec check — quote the design line: missing or partial · not asked for · implemented but wrong ·
the line itself fails in a real case (input → wrong result: the design can be wrong)
## Break it — hunt real failures (input/state → wrong result; no evidence = not a finding):
- boundaries & ordering: null/empty/unsorted/malformed input, slice/escape/encoding order, length/regex limits
- failure state & concurrency: partial-failure cleanup/rollback, races/locks, idempotency, leaked resources
- outside the diff: callers/contracts/parity broken by changed fields or behaviour; if UI/CSS changed,
  selector specificity/cascade order, `@container`/responsive overrides, safe-area/touch-target collisions
## Test check — each test added for new behaviour: would it fail with the change reverted (judge from
the diff)? fed real input (or its real shape), not output of the code under test? asserts real behaviour
(not unverified mocks or unreachable branches)? A no is a required change.
## Required changes (file:line + 1-line code quote from diff + concrete failure)   ## Suggestions   ## Not checked
```
**G — approval gate**
```
## Design ready — approval requested
Document · one-line summary · product plan: its assumptions, or none (why) · execution & implementers
(single unit vs parallel units `U1..Uk`; per unit exact `claude · claude-sonnet-5-6 · high` or
`· xhigh` with Hard/Risk reason; you may change the model or effort here) · reviewers used so far, and any
Gemini fallback (which role, why) · scope (N files, per-unit split) · key decisions · review: raised /
accepted / rebutted / deferred (a failed or partial review is stated) · not doing · definition of done ·
risks · repo lines not followed (foundation, GEMINI.md, CLAUDE.md, guides), and why
Reply "approve" or "go", or tell me what to change.
```
**P — product plan** (in the user's language; what users see and do, no files, APIs or schemas)
```
## Goal — who gets what  ## Flows — each actor's steps, happy path first
## Policies and edge cases — rules, limits, permissions, failure, empty / duplicate / late input, each
with its behaviour  ## Existing options — how products in this domain do it, searched today
(`search_web`), sources with dates (or none); a source the design relies on is searched/verified first
## Not doing  ## Open questions — business calls only, each with options and your recommendation
```
**S — worker spec** (written to `/tmp/team/<slug>/spec-<id>.md`)
```
Read the design doc first: <absolute path>. Implement <all of it | unit U… | slice S…> in its order.
Before coding, read the repo's CLAUDE.md, GEMINI.md and AGENTS.md files covering the paths you touch
(root and nested) and follow them, except lines on who implements or how the team works.
Architecture and interfaces are already settled in the design doc: spend your reasoning depth on
edge-case correctness, existing caller compatibility, and test fidelity — never on redesigning settled
interfaces. Ask (the preamble's `ask`) before deviating or cutting anything; no plan mode; don't commit.
Definition of done: <commands>; run it once at the end, minus `after <step>` commands (a fix round: only
what failed and what covers the files you changed), and put the results in worker_done. While working,
run only the tests your change touches; the coordinator runs the full suites.
Only touch <the doc's scope | your assigned unit/slice files — never edit docs/design/ or files owned by
sibling parallel units>. List every modified and newly created file in worker_done --files-modified.
ponytail is on: use it for how you write the code, but build everything the design specifies. Write your
questions and worker_done in <the user's language>.
```
**T — report**: first, each goal and done criterion of the user's request or milestone: met / partly /
not, with evidence (a file, a command's output) — a partly or not opens the report and the work is not
called done · design doc · Gemini fallbacks and Gemini workers (role, reason), or none · workers (`agent · model ·
effort`, parallel units/slices and dispatch ids, or none: why) · reviewers used
(the `reviewer:` line of each run, plus whether an
integrated whole-diff or fresh-eyes Round 2 ran, and how any `## Not checked` code paths were resolved) · files · what review changed · code review rounds
and fixes · `ponytail-review` applied / rejected · tests and full suites (fresh output from your own run;
after a fix, which ones re-ran) · production steps left to do (the design doc's: who, where) · open
issues, and deferred findings with why (put off after round 2 first) · last line, unless the run
stopped for the user's decision: the message that starts the next feature or milestone (or this one's
remaining slices) in a new agy conversation.

## Gotchas
- Run long commands (full suites, builds, ≥2 parallel `<RUN_AGENT>` calls) with `run_command` in the
  background (`WaitMsBeforeAsync: 500`), output to `/tmp/team/<slug>/` (wait for automatic background task
  completion notification; don't poll).
- **Never call `invoke_subagent` inside `/team`** (not even omitting `Model`): all surveys and reviews go
  exclusively through `~/.gemini/config/skills/team/run-agent.sh` so model IDs and billing checks
  are enforced in code.
- `team-survey` has only `read_file` (no web access); `team-reviewer` has only file reads and web search
  (on Claude also grep and glob, 30-minute limit, no hooks, plugins or MCP). Missing/broken on both models → the review failed: say so. Never review through a write-capable agent.
- No `## Verdict:` in a reviewer's JSON response → re-invoke `<RUN_AGENT>` once with `<conversation_id>`
  requiring `## Verdict:`; still nothing → the review failed (say so). A review that lists unchecked code
  paths in `## Not checked` is partial and blocks full approval until verified directly or closed via
  Round 2 / a targeted follow-up reviewer (Rules: Independent review).
- A Claude worker can park on a prompt only a human can answer (folder trust, plan mode, a question card):
  `orca orchestration worker-show --dispatch <dispatch_id> --json` shows it as a non-null
  `observation.agentWait`; tell the user which tab needs them.
- Lost track of Orca mail? `orca orchestration inbox --terminal run:<run_id> --limit 50 --json` shows
  messages already delivered.
- Orca may inject a notice ("You have N orchestration message…") as a user turn in terminal mode. It
  isn't the user: process the message per "Orca worker" and answer briefly if still waiting on others.

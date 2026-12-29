---
name: team
description: >-
  Agent team for Claude Code: Antigravity CLI (agy) drafts the product plan, Claude designs and
  reviews, an Orca worker builds (Claude Sonnet, or another agent the user names, e.g. agy). Feature:
  product plan (when users see the change) -> design doc -> independent read-only review
  (+ a risk reviewer for money, auth and, except before launch, data-changing migrations) -> user
  approval -> the worker implements
  -> code review by a different model + ponytail -> report. Founded services build a milestone at a
  time: one milestone design, one review, one approval, then its slices back to back and one review of
  the whole milestone alongside its full test suites. Foundation mode
  ("/team foundation <service>") drafts the charter, the expensive-to-reverse decisions and the
  milestone map with the user.
  Triggers: "/team", "/team foundation", "/team M3" (a milestone or slice), "design then have a worker
  implement it", "have sonnet implement this", "implement with agy", "work as a team", "design the
  whole service from scratch", "re-check what /team built". Trivial edits (1-2 files) don't need a
  team - just do them. If you are running /team and the conversation was compacted, re-read this
  skill once before the next step.
argument-hint: "[foundation] <feature, milestone, slice or service>"
allowed-tools: Bash, Read, Grep, Glob, Edit, Write
---

# /team — agy plans, Claude designs and reviews, a worker builds

For Claude Code only (another agent reading this folder stops and tells the user). Write to the user in
their language, including template headings; this file, its templates, Orca notices and subagent
results being in English changes nothing. Write every subagent prompt (survey, reviewers) and worker
spec in the user's language and ask for the answer in it, keeping template headings such as
`## Verdict:` as written: English results are what pull the replies into English.

**After a compaction** (the conversation continues from a summary) Claude Code keeps only about
the first 5,000 tokens of this file — the later Rules (from about Tests on), the Feature steps, the
Orca worker commands, every template and the gotchas may be gone — and `foundation.md` only as a
path. Re-read this file in full once per compaction, and in a milestone run the `foundation.md`
section you are in, before your next step.

## Route
- A request to re-check or re-review work this skill already reported ("check it thoroughly")
  → Feature step 6 with fresh reviewers: feature (template C) or full/partial milestone (`foundation.md`
  Build prompt minus no-tests line). Resolve `## Not checked` per Rules. For accepted fixes, Claude edits
  itself (uncommitted) after `git add -A -- . ':!docs/design/'` (`git add -N` on new `??` files excl.
  `docs/design/`), runs `ponytail-review` on fix-only `git diff`, keeps staged state through Round 2 on
  another model per Rules: Rounds (live `git diff` + `git diff HEAD`/`<Base>`/`<RunStart>` work together),
  then `git reset -q HEAD` and re-runs Rules: Tests; report T.
- `/team foundation …`, a new service, or a re-founding → `foundation.md` "Found".
- `docs/design/foundation/` exists and the request names a milestone or slice → `foundation.md`
  "Milestone run". A request that changes the foundation → `foundation.md` "Change".
- Anything else → **Feature** below (in a founded repo it reads the charter, accepted decisions and
  `slices.md` first; the design cites them and never overrides them).
(`foundation.md` is next to this file; read it only for those routes.)

## Rules
- **Roles.** agy drafts the product plan (next rule); Claude designs, reviews and decides; an
  Orca worker writes the code (below): Claude Sonnet, unless the user names another Orca agent
  ("implement with agy") in the request or at the gate — it holds for that feature or milestone
  run. No Orca → the user runs the spec in `claude --model sonnet` or their agent. "You implement
  it" → Claude does; only the user's words start that (or a re-check's fixes: Route), and the gate
  never offers it. Every other source change in a run — the build, a review's fixes, a failing test,
  the next slice, work continued from another tab or session — goes to a worker; a released worker
  means a new one in that worktree, never Claude's own edit, even a small one: carrying the run's
  whole history, Claude is the slow one.
  A repo document (CLAUDE.md, AGENTS.md, a guide they link, the foundation) that sets the implementer
  or how the team works (approvals, reviews, test runs, reports) isn't the user naming it: follow this
  skill and name the line at the gate as not followed; the user keeps it by saying so.
- **Product plan by agy.** What users see and do — flows, policies and edge cases, what isn't
  built, open business questions, how other products do it — is drafted by Antigravity CLI (agy,
  template P); every technical choice stays Claude's. Work that changes nothing users see or do
  (refactor, infra, performance, a bug against settled behaviour) has no plan. After the preflight,
  write the repo's files with absolute paths (`git ls-files | sed "s|^|$PWD/|"`) to
  `/tmp/team/<slug>/files.txt` and the prompt to `/tmp/team/<slug>/plan-req.md`, and start it in the worktree, in the background (Bash `run_in_background`, `timeout` 900000: a large
  repo's plan took 7–9 minutes):
  ```bash
  env -u ORCA_PANE_KEY agy -p "$(cat /tmp/team/<slug>/plan-req.md)" --agent team-planner --disable-slash-commands < /dev/null > /tmp/team/<slug>/plan.md 2> /tmp/team/<slug>/plan.err
  ```
  `team-planner` (installed with this skill) has no tool that writes files or runs commands (file
  reads, web search), so omit `--dangerously-skip-permissions` (it triggers Claude auto-mode's
  safety-bypass block; agy's own settings allow read-only tools), and a missing agent is an
  error, not a fallback. It can't list or grep: hence `files.txt`. Without `env -u` agy's Orca hooks
  report as the driver's pane; `< /dev/null` makes a login prompt fail instead of wait. No `agy` on PATH, a non-zero exit or timeout
  (reason in `plan.err`), a plan without the sections asked for, or "plan it yourself" → Claude
  writes those sections, and the gate says why.
  The plan is a draft, not evidence: a claim the code or the foundation contradicts is corrected; a
  source it cites is opened before the design relies on it. Open questions: up to 4 that most change
  the design go to the user before the design doc (AskUserQuestion, recommended option first); the
  rest take the plan's recommendation and go on the gate as assumptions (a charter asks them all:
  `foundation.md` Found).
- **Approve before code.** Nothing is implemented until the user approves the design (or milestone).
  Only an explicit "proceed without approval" in the request skips the gate.
- **Before launch** (charter `Stage: pre-launch`; no charter → not before launch) the database holds
  test data: Claude and workers may write to it to verify (reviewers stay read-only). Otherwise never
  write to production databases to verify.
- Messages, payments and paid APIs are never used to verify. A source you can't reach → write `not
  verified: <reason>`, never a guess. Post-review steps (applying a migration, deploying) wait for the
  code review's approval. Commit only when the user asks (a milestone approval covers its per-slice
  local commits, their fix commits and the milestone review's fix). Scratch files go to
  `/tmp/team/<slug>/`.
- **Independent review.** Every design and every diff is reviewed by a read-only `team-reviewer`
  subagent. A **risk reviewer** joins in parallel for money, auth/permissions, every foundation
  review, and — except before launch (the Before launch rule) — migrations that change or drop
  existing data and customer data; a project's foundation may name more. Every review prompt is
  self-contained (paths, measured facts, the template) and ends with: "Review only: no edits, no
  DB/MCP writes, no deploys, no integration tests that write. Don't re-run the definition of done or
  a full suite: Claude runs them. Run a test only to check one thing, e.g. that a test fails on a
  copy outside the repo with the change reverted. Stop after 45 tool calls (60 for milestone design,
  integrated/milestone whole-diff, foundation, or launch risk reviews) and list what you didn't check."
  Wait for every reviewer, verify each finding against the code; accept, rebut with evidence, or defer
  (Deferring a finding). Unchecked code/caller/diff paths in `## Not checked` (excl. env limits: tests,
  live APIs/devices) block approval: fold into Fresh-eyes Round 2 if Round 2 runs; on clean approval,
  verify ≤3 directly or run one targeted Round 1 completion reviewer (no Round 2 cost). If paths still
  remain after the last round / completion: verify ≤3 directly (record in T), else stop and report partial.
- **Code is reviewed by a different model than its author**: written by Sonnet or a non-Claude agent
  → `model: "opus"`, otherwise `model: "sonnet"` (always pass it).
- **ponytail is mandatory.** The design reviewer applies its ladder to every component;
  `ponytail-review` runs on every diff. Where ponytail and these rules clash, these rules win:
  documents are written in full, gates are never skipped, the worker asks before cutting anything the
  design specifies.
- **Rounds**: design ≤2, code ≤2 (3: step 6); round 2 uses SendMessage on changes for small fixes
  (<100 diff lines, <3 files, zero unchecked code), else a fresh reviewer on full updated diff (or full
  updated doc(s) + template R for doc reviews; assigned area if split) + Round 1 delta + unchecked paths.
  Unapproved after it: design → stop, report both sides; code → step 6.
- **A design change after review** → revise the doc. A gate edit, a worker question or an accepted
  `ponytail-review` item that changes an interface: one review round on that change. A review finding
  that the design itself is wrong: the fix follows the revised line and the reviewer that raised it
  checks both in its round 2. A substantial change shows the gate again.
- **Deferring a finding** depends on the harm it can cause, never on slice or file boundaries ("this
  slice doesn't touch the database"). One that can lose real data (not test data) or money, do
  something that can't be undone, cut someone off, expose private data or secrets, or show a real
  person something false is never deferred: it gets its own fix round now, even outside the slice
  (a sibling's file: step 6), and a business call in it goes to the user. Every deferral goes under `Deferred` in the design
  doc with its reason; one held for the milestone's fix is marked `→ milestone fix`. A deferred
  Critical or required change is named in round 2 like a rebuttal; a review whose only open items
  are deferred counts as approved once its round 2 doesn't contest a deferral.
- **Parallel where it pays**: survey with parallel Explore agents per area; independent slices build in
  parallel, each in its own worktree; a large diff (>30 files or >1,500 diff lines) gets one reviewer per
  area (up to 3). Survey agents — Explore
  and the agent searching today's options — get `model: "sonnet"`: they find and quote, Claude decides.
- **Tests: narrow per change, full once** (how often and how widely tests run is how the team works).
  - A definition of done names the tests covering the change — lint, types, and the unit, integration
    and e2e tests it touches (leave full production builds such as `next build` to the full suites
    unless the change touches build/bundler config). The worker runs it once at the end, Claude once
    in review; a fix round re-runs only what failed and what covers the files it changed. A command
    that needs a post-review step (a migration applied) is marked `after <step>` and runs right after
    that step.
  - The full suites — every test command the project has, lint, types and build included, or `none` —
    are listed once in the design and run once by Claude: when the code review approves a feature, or
    at the end of a milestone run (skipping any command Claude already ran and passed on the exact
    same tree with no fix or post-review step in between).
  - Repeated runs ("3 times in a row") only for a test the design notes as flaky, citing the run that
    showed it. A suite that can't run part of itself (the design proposes a filter) runs once at the
    end of a change that edits it, otherwise only with the full suites.
  - A failure in the full suites or an `after` command: a test that exists on the base commit and
    fails there too, or passes on one re-run without being touched by this work, is reported, not
    fixed. Otherwise one fix round (milestone runs: `foundation.md` Build). For a feature, use this fix
    cycle: stage feature files (`git add -A -- . ':!docs/design/'` so `docs/design/` stays untracked and
    unstaged `git diff` isolates the fix), send the fix to the worker (or start a new one in `current`),
    run `git add -N` only on newly created untracked (`??`) fix files (excluding `docs/design/`), and run
    `ponytail-review` on the fix-only `git diff`. Before Round 1, run `git reset -q HEAD` and temporarily
    `git add -N` on untracked feature files (excluding `docs/design/`) so `git diff HEAD` includes them,
    then run one fresh whole-diff code review (template C on `git diff HEAD`, noting the fix; different
    model per Rules, + risk reviewer if risky; 60 tool-call cap). If Round 1 returns `REQUEST_CHANGES`,
    repeat the fix cycle (once per further round) and — keeping that staged + `add -N` state intact through Round 2 so live
    `git diff` (Resumed SendMessage) and `git diff HEAD` (Fresh-eyes) work simultaneously — run Round 2 per
    Rules: Rounds. On approval or stop, always run `git reset -q HEAD` to clear staged
    and `intent-to-add` entries. Re-run what failed and what covers
    the changed files (after any post-review step the fix needs), leaving the feature uncommitted. Still
    failing, or stopped by step 6 "After round 2" → `git reset -q HEAD`, stop, and report both sides.
- **Preflight**, once before the survey:
  - `ponytail:ponytail-review` is in the skill list; missing → give `/plugin marketplace add
    DietrichGebert/ponytail` + `/plugin install ponytail@ponytail` and stop.
  - `claude mcp list` in the worktree: context7 and the project's database MCP (if it has one) must
    show Connected. **"Needs authentication" is a stop, before any survey or design work**: ask the
    user to run `/mcp` and log in to that server (or start the login with its `…__authenticate` tool,
    found with ToolSearch, and give them the URL), end your turn, and continue when they say it's done.
    Never work around it with web search. Failed or not installed → say so once, go on, and write
    `not verified: <reason>` where it would have been used.
  - `git fetch` (failed → say so; no remote → the local default branch), then compare HEAD with the
    branch this work will merge into (`<base>`, usually `origin/<default branch>`). Behind it with
    nothing of its own (no commits `<base>` lacks, no uncommitted changes to tracked files) →
    `git switch -c <branch> --no-track <base>`; anything else stays, such as a milestone branch with
    unmerged slices. Say in one line which branch the survey reads and how far behind `<base>` it is
    (a squash-merged branch looks like its own commits: the user may say to switch).

## Feature
1. **Survey** (≤10 minutes), with the product plan (Rules) running alongside when users see the
   change: existing assets, call sites (prefer `ast-grep` over `grep` for symbol/call-site lookups when supported), measured scale from read-only sources.
   Broad codebase → parallel Explore agents, one per area. If the design picks something new (a tool,
   service, library or approach), one more agent searches today's options for it on the web and in
   official docs (context7): the model's memory has gaps even before its cutoff, so the choice rests on
   what was found, not what was recalled. Then read the plan and ask its open questions (Rules).
2. **Design doc** `docs/design/<YYYYMMDD>-<slug>.md` (template D). Skeleton first, then fill in.
3. **Design review** (template R): write `/tmp/team/<slug>/<name>-req.md` (paths, measured facts,
   template R) and start the reviewer (+ risk reviewer) in one message. Resolve any unchecked code paths in
   `## Not checked` and run Round 2 per Rules: Rounds whenever Round 1 returned `needs revision` or a
   Critical was rebutted or deferred (`Accepted: … → changed: … / Rebutted: … — evidence: … / Deferred: … —
   why: …`).
4. **Gate** (template G): show it, end your turn, wait.
5. **Build**: the worker with the spec (template S). Claude doesn't edit source meanwhile. A
   worker question that changes the design → revise the doc before answering (foundation-level →
   `foundation.md` "Change").
6. **Code review**, together: reviewer with template C (worktree path, changed files, design doc,
   what to check hard — point to the design's sections instead of restating their rules: a restated
   rule becomes the reviewer's answer key); Claude checks `git diff --stat` against the reported
   files and the doc's scope and re-runs the definition of done, minus `after <step>` commands (the
   worker's report is a claim, not evidence); `ponytail-review` on the diff through the Skill tool —
   judge each item like a finding (it never cuts validation, data-loss handling, security); a failed
   pass is reported, never read as "lean already". Before sending accepted items back to the same worker as
   "Apply review: …", stage prior changes (`git -C <worktree> add -A -- . ':!docs/design/'`) so unstaged
   `git diff` isolates the fix; when the fix settles, run `git -C <worktree> add -N` on new `??` fix files
   (excluding `docs/design/`), measure `<100` diff lines / `<3` files and run `ponytail-review` on fix-only
   `git diff`, then — keeping that staged + `add -N` state intact through Round 2 so live `git diff`
   (Resumed SendMessage) and `git diff HEAD` (Fresh-eyes) work simultaneously — run Round 2 per Rules:
   Rounds; always run `git -C <worktree> reset -q HEAD` on approval or stop, and resolve any unchecked code
   paths in `## Not checked` per Rules before approving.
   - **After round 2** (code reviews; count all its reviewers' required findings together), in this order:
     1. *Stop* and report both sides: a finding needs a design change, came back after a fix, or is contested.
     2. *Put off*, milestone slices only: findings that harm nobody if left as they are (nothing in an
        area that calls for a risk reviewer, none of the harms under Deferring a finding), that no later
        slice depends on, and whose fixes together stay <100 diff lines and <3 files → `→ milestone fix` under `Deferred`, named in the
        report. With nothing else left the slice counts as approved: go on without asking.
     3. *Round 3*, once, without asking, for the rest: the fix is clear and there are fewer findings than
        after round 1 → the worker fixes it (stage the earlier work first, so `git diff` shows only this fix);
        the reviewers that raised it and any whose area the fix touches check it as in round 2, plus a risk
        reviewer if it newly touches an area that calls for one. Then apply 1 and 2 again.
     4. Anything else, or anything still left after round 3 → stop as in 1.
     The end-of-run whole-diff review can't put off.
   - **Open `→ milestone fix` items block production**, whichever run left them: before a deploy or a
     post-review step that reaches production, look for them (`grep -rn '→ milestone fix' docs/design/`) and
     fix them in their own fix round (reviewed like a slice, committed only in a milestone run, deleted
     from `Deferred`, not put off again). A partial run's report lists them.
   - A file Claude adds to a fix round counts as in scope and is committed with it; a fix in any round
     that newly touches an area that calls for a risk reviewer adds one. If a parallel sibling owns the
     file (this comes before 1–4), neither waits for the other: note the finding under `Deferred` as
     `→ milestone fix`, and once both are integrated fix it there in its own fix round, before starting
     anything else (the sibling stopped or was dropped → stop as in 1).
   Once the code review approves a feature, Claude runs its post-review steps (the user's: wait for
   their "done") and `after <step>` commands, then the full suites (Rules: Tests); a milestone's
   slices leave the full suites to the end of the run.
7. **Report** (template T).

## Orca worker
- Needs an Orca worktree: `orca worktree current --json` → `"ok": true`. Without Orca, after the gate
  give the user the spec with "ask me here" instead of `ask` and "list the modified files and the
  definition-of-done output" instead of `worker_done`; they come back for step 6.
- Orca's own guide (`orca skills get orchestration`) is the authority on commands; where it and this
  file disagree, the guide wins.
- Start (one run per feature or milestone):
  ```bash
  orca orchestration run-create --objective "<feature>" --json
  orca orchestration worker-start --spec "<spec>" --worktree current --agent claude --model sonnet --timeout-ms 120000 --json   # Bash timeout ≥180000
  # another implementer: --agent <its Orca id: antigravity for agy, codex> and no --model (it runs its own configured model)
  orca orchestration worker-show --dispatch <ctx_id> --json     # → terminal handle
  orca terminal read --terminal <handle> --screen --json        # must show the chosen agent (Claude: a Sonnet model), or stop
  # no terminal → orca orchestration worker-read --dispatch <ctx_id> --source auto --json
  ```
  `worker-start` exits non-zero → don't relaunch: read `failedStage` and `residualResources`.
  Parallel slices in child worktrees: `foundation.md` Build.
- Next task for the same worker (a fix round, or the next slice): `worker-start --spec "<spec>"
  --terminal <handle> --worktree <its worktree: current | path:<child>> --json` once its dispatch
  settled, then `--ack` the old delivery and wait on the new dispatch. A released worker's slice
  restarts with a new worker in that slice's worktree (`--worktree path:<path>`, same `--agent` and
  `--model`).
- Wait: `orca orchestration check --wait --types worker_done,escalation,question --timeout-ms 540000
  --json` (Bash timeout 600000); process every message (a question → `orca orchestration reply --id
  <msg_id> --body "<answer>" --json`), accept `worker_done` only from the dispatch you're waiting on,
  then `--ack <deliveryId>`. Timeouts and empty waits are normal (a build takes 15–60 minutes). After
  three empty waits: `worker-list --run <run_id> --include-remote --json` and `worker-show --dispatch <ctx_id> --json` — a non-null
  `observation.agentWait` is a prompt only a human can answer; answer it with `orca terminal send`.
- **Stalled worker** (some agents have no model timeout and wait forever on a dropped response): after
  each empty wait read its screen; two in a row showing the same model step (thinking or responding,
  not a running command) with nothing new but the elapsed timer → `worker-stop --dispatch <ctx_id>`,
  then a new worker in the same worktree (same `--agent`/`--model`) with the spec plus "A stopped
  worker left partial work here (`git status`, `git diff`): keep what fits the design, finish the
  rest." One restart per slice; stalled again → stop and report.
- Finish: `worker-release --dispatch <ctx_id>` for every settled dispatch (before removing its
  worktree); `worker-list --run <run_id> --terminal-state reclaimable` must return none. Never stop or
  release because of a timeout or idle (a stall is neither).

## Templates
**D — design doc**
```
Goal (one paragraph) · Product plan: flows, policies and edge cases as decided, and the assumptions
(none when users don't see the change) · Foundation refs (if any) · Scope: files to create/modify ·
Interfaces, schemas,
signatures · Implementation order · Definition of done: the commands covering this change (Rules:
Tests; `after <step>` for one that needs a post-review step) · Full suites (a milestone lists them
once, at its end) · Do-not-touch · Not doing (and why) · Production steps: what it needs to work in
production (settings, secrets, schedulers, external setup), each with who and where, or none ·
Deferred (findings any review left for later, each with why) — a milestone has these last two once,
at its end
+ for anything new it picks: the options found today and why this one, with sources and dates
```
**R — design review request**
```
Break the design; list only problems, each with evidence (file:line / behaviour / contract). Check:
files and call sites exist; signatures match the code; regressions, migrations, rollback; a row,
field, state or setting whose meaning changes: every function, screen and job that reads or writes it
is in the scope or under Not doing; definition of done runnable and no wider than the change (no full
suites, no repeats without a noted flake);
money/data: double-processing, races, state on failure; anything the implementer would have to guess;
something in the repo, or available today, already does this (cite source and date); hand-rolled what
the platform already provides (auth, queues, cron, rate limits); ponytail ladder on every component
(needed at all? reuse? stdlib? native? one line?); contradicts the foundation; a flow or edge case the
product plan or the design misses, or a rule that fails on a real case (input → result); a production
step missing.
## Critical (evidence required)  ## Missing  ## Ambiguous (questions)  ## Cut (ponytail)  ## Not checked
## Verdict: needs revision | ready
```
**C — code review format**
```
## Verdict: APPROVE | REQUEST_CHANGES
## Spec check — quote the design line: missing or partial · not asked for · implemented but wrong ·
the line itself fails in a real case (input → wrong result: the design can be wrong)
## Break it — hunt real failures (input/state → wrong result; no evidence = not a finding):
- boundaries & ordering: null/empty/unsorted/malformed input, slice/escape/encoding order, length/regex limits
- failure state & concurrency: partial-failure cleanup/rollback, races/locks, idempotency, leaked resources
- outside the diff: callers/contracts/parity broken by changed fields or behaviour; if UI/CSS changed,
  selector specificity/cascade order, `@container`/responsive overrides, safe-area/touch-target collisions
## Test check — each test added for new behaviour: fails with the change reverted? fed real input (or
its real shape), not output of the code under test? asserts real behaviour (not unverified mocks or
unreachable branches)? A no is a required change.
## Required changes (file:line + 1-line code quote from diff + concrete failure)   ## Suggestions   ## Not checked
```
**G — approval gate**
```
## Design ready — approval requested
Document · one-line summary · product plan: agy | Claude (why) | none, and its assumptions ·
implementer (one agent · model, never "A or B"; the user may change it here) · scope (N
files) · key decisions · review: raised / accepted / rebutted / deferred
(a failed or partial review is stated) · not doing · definition of done · risks · repo lines not followed
(foundation, CLAUDE.md, guides), and why
Reply "approve" or "go", or tell me what to change.
```
**P — product plan prompt** (in the user's language)
```
Plan only what users see and do; no files, APIs or schemas (Claude designs those). The repo's files
are listed in /tmp/team/<slug>/files.txt; read by absolute path its CLAUDE.md files and README<, and
docs/design/foundation/ — charter, accepted decisions, slices.md: follow them, never override them>,
and the code the request touches. Request: <request>. Answer in
this reply, in <the user's language>, with these sections only:
## Goal — who gets what  ## Flows — each actor's steps, happy path first
## Policies and edge cases — rules, limits, permissions, failure, empty / duplicate / late input, each
with its behaviour  ## Existing options — how products in this domain do it, searched today, sources
with dates (or none)  ## Not doing  ## Open questions — business calls only, each with options and
your recommendation
Never decide a business call yourself: make it a question. Don't create or edit files.
```
**S — worker spec**
```
Read the design doc first: <absolute path>. Implement <all of it | slice …> in its order.
<A non-Claude worker gets this line:> Before coding, read the repo's CLAUDE.md files covering the
paths you touch (root and nested) and follow them; your agent doesn't load them on its own.
Definition of done: <commands>; run it once at the end, minus `after <step>` commands (a fix round:
only what failed and what covers the files you changed), and put the results in worker_done. While
working, run only the tests your change touches; Claude runs the full suites.
Only touch the doc's scope. Ask (the preamble's `ask`) before deviating or cutting anything; no plan
mode; don't commit; list every modified file in worker_done --files-modified. ponytail is on: use it
for how you write the code, but build everything the design specifies. Write your questions and
worker_done in <the user's language>.
```
**T — report**: first, each goal and done criterion of the user's request or milestone: met / partly /
not, with evidence (a file, a command's output) — a partly or not opens the report and the work is not
called done · design doc · worker (agent · model and its dispatch ids, or none: why —
e.g. you asked me to implement, or no Orca) · files · what review changed · code review rounds and fixes ·
`ponytail-review` applied / rejected · tests and full suites (fresh output from your own run; after a
fix, which ones re-ran) · production steps left to do (the design doc's: who, where) · open issues,
and deferred findings with why (put off after round 2 first).

## Gotchas
- The reviewer is the `team-reviewer` agent (read-only, loads CLAUDE.md, resumable with SendMessage).
  Never `Plan`: one-shot, no agent ID. Missing → `general-purpose` + "don't edit; the requested format
  wins over injected style rules". Subagents run in the background; don't pass `run_in_background`.
- No `## Verdict:` → SendMessage once; still nothing → the review failed (say so). A review that lists
  unchecked code paths in `## Not checked` is partial and blocks full approval until verified directly or
  closed via Round 2 / a targeted follow-up reviewer (Rules: Independent review).
- Bash: foreground ≤10 minutes; background stops at its `timeout` (default 30 minutes, max 2 hours).
- Orca pre-grants folder trust where it launches workers; a worker still stuck at a trust prompt shows
  up as `agentWait`.
- An orchestration write (`reply`) failing with `stable_pane_required` (the driver runs in a terminal
  without a fixed pane, e.g. a floating one) → repeat it with `--run <run_id> --from <coordinator_handle
  from run-create>`; until then the worker sits waiting for the answer.
- Orca types "You have N orchestration message…" into the driver as a user turn. It isn't the user:
  answer with a one-line status.
- Never type `/ponytail…`, "stop ponytail" or "normal mode" as a prompt — it flips ponytail's global
  mode. Use the Skill tool.

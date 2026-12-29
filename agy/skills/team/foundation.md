# /team: founded services

Part of the team skill: its Model & Role Matrix (models, `sonnet-high`/`sonnet-xhigh`, Gemini fallback), Rules,
`<RUN_AGENT>` (`~/.gemini/config/skills/team/run-agent.sh`), Orca worker commands and templates (D, R, C,
S, T) are in `SKILL.md`, already loaded. `docs/design/foundation/` is **canonical** for what gets built:
design docs cite it and never override it; it changes only through **Change**. How the team works — who
implements and on which model, parallel fan-out, approval unit, review rounds and reviewer
models, how often and how widely tests run, reports — belongs to this skill, not to the foundation, so a
skill update reaches every service.
```
docs/design/foundation/
  charter.md                what the service is — the user's decisions
  decisions/NNN-<slug>.md   one expensive-to-reverse decision each
  slices.md                 milestones, their slices, status
```

## Found
1. **Inventory**: run `SKILL.md` Preflight first (`<RUN_AGENT> --preflight`). A foundation already exists
   → update it, don't recreate it. Read the existing docs, code and infra (parallel `<RUN_AGENT>
   gemini-4-hydrogen-high team-survey` runs when broad; direct reads when narrow); one canonical place per
   decision (extract into the foundation, leave a pointer; whether to edit the user's docs is a charter
   question). Measure what exists, read-only.
2. **Charter** (the user decides, the Neon coordinator drafts; 1–2 pages) plus candidate milestones as
   user-visible capabilities, by SKILL Rules: Product plan with these sections instead of template P's
   (an existing charter: only the changes; `Stage` and caps are questions unless measured):
   ```
   One line: what, for whom · Who does what: core flows · Success / failure: observable signals ·
   Design caps: the scale to hold · Not doing · Stage: pre-launch | live (live = real users or
   customer data exist — in this service, or in another product on its database) · Open questions
   ```
   Every unknown is a question, never a guessed business decision: ask in batches of up to 4
   (`ask_question` tool, recommended option first). **Gate**: show one line, caps, non-goals, candidate
   milestones, open questions; end your turn. Go on only on "OK" / "approve" / "go".
3. **Decisions**: only what is expensive to reverse once code or data depend on it. Check: data model
   and source of truth, identity/auth, tenancy and permissions, external integrations, money and
   document flow, runtime and background work, observability. Not a decision: how the team works
   (above); a safety rule that follows from a decision is. Before launch (SKILL Rules) the data is test
   data: a safety rule stays only where a mistake reaches users, money, secrets or an external service
   (messages, paid APIs); everywhere else take the cheaper option and write `Revisit when: launch`
   (e.g. one shared database before launch → apply and fix forward, no trial runs). One page each:
   ```
   # NNN <title>
   Status: proposed | accepted | superseded by NNN | rejected
   Context (charter lines, measured facts) · Decision · Options considered (reuse / platform primitive
   / simplest / what today's search found — why not) · Currency: searched, not recalled — sources with
   dates · Consequences (a safety rule: its estimated cost per slice, and the cheaper option) ·
   Revisit when (an observable signal tied to the caps) · Not built
   ```
4. **Milestone map** → `slices.md`, from the candidate milestones approved with the charter, ordered as
   below; the foundation gate names any merged, split, dropped or added. A milestone is one user-visible
   capability made of 2–6 slices; a slice is what one reviewer can review in one pass (roughly ≤30
   files and ≤1,500 diff lines, ≤1 hour of worker time).
   **Shape every milestone for parallel worker fan-out:** isolate shared schemas, migrations and
   cross-slice contracts into a thin initial slice (`S<m>a`), then split independent capability/module
   work into disjoint-file slices (`S<m>b`, `S<m>c`, `S<m>d`…) so they build concurrently in parallel
   child worktrees as soon as `S<m>a` commits.
   M1 is a walking skeleton: the thinnest end-to-end path touching every decision once, outside
   production. Then order by risk (least-proven decision first), then value. Per slice: goal / decisions
   / scope (modules & disjoint files) / definition of done (SKILL Rules: Tests) / depends on / risk &
   worker tier (`sonnet-high` default, or `sonnet-xhigh` when hitting SKILL's
   Hard/Risk bar: money, auth, concurrency/locks, or data-changing migration except before launch). Status
   `todo` → `done` (reviewed and committed); `blocked: <reason>`. Detail M1 only.
5. **Review**: write `/tmp/team/<slug>/ls-files.txt` (if code exists) and separate request files
   (`foundation-req.md` for the standard one; `foundation-risk-req.md` for the risk lens per SKILL Rules:
   Parallel risk-lens format), then run parallel reviewer (`<RUN_AGENT> claude-opus-5-6-high team-reviewer`)
   + dedicated risk-lens reviewer (`<RUN_AGENT> claude-opus-5-6-xhigh team-reviewer`, `WaitMsBeforeAsync:
   500`, in one turn): the standard reviewer checks template R plus contradictions (decision vs charter, decision vs
   decision, slice vs decision), a missing expensive decision or a cheap one listed, over-building against
   the caps, a safety rule whose cost the stage doesn't justify, M1 really touching every decision, and a
   slice too big or needlessly serialized when a thin `S<m>a` contract slice would unlock parallel slices;
   the risk reviewer focuses strictly on risk-related contradictions, missing security/money/data-loss decisions,
   and safety-rule gaps. Resolve any unchecked code paths in `## Not checked` and run Round 2 per SKILL
   Rules: When Round 2 runs (≤2 rounds).
6. **Gate**, then end your turn:
   ```
   ## Foundation ready — approval requested
   Charter one line · decisions (one line each, + what review changed) · M1 slices (parallel groups &
   worker tiers), later milestones one line each (candidate milestones merged, split, dropped or added,
   and why) · review: raised / accepted / rebutted · contested (your call) · open
   questions · any Gemini fallback (role, why)
   Reply "approve" and I'll give you the message that starts M1, or tell me what to change.
   ```
   Approved → decisions `accepted`; then give the message that
   starts M1 in a new agy conversation (SKILL Rules: One feature or milestone per conversation).

## Milestone run
Entered for a milestone ("M5 진행해", `/team M5`) or a slice (that slice plus its unfinished
dependencies). **The foundation wins on what to build and on the safety rules that follow from its
decisions** (extra risk areas, database rules, what a test must check). **How the team works follows
this skill (its Billing rule included)**: a foundation line that sets the
implementer (e.g. Codex), approval unit, review procedure, test runs or reports is never followed.
Before launch, neither is a safety rule that guards only test data (not users, money, secrets or external
services). The gate names each such line ("015: Codex implements → not followed: Orca worker
`claude · claude-sonnet-5-6`"; a safety rule
with its cost per slice) and the milestone design doc records it; the user may keep a non-billing process
rule by saying so, or drop it for good with a Change (SKILL's Billing rule always holds: no API keys, Carbon or other vendors' agents). The user
saying "you implement it" in the request still wins.
1. **Plan** (≤10 minutes, `SKILL.md` Preflight first, then parallel `<RUN_AGENT> gemini-4-hydrogen-high
   team-survey` per area when broad, plus SKILL step 1's coordinator `search_web` when a slice picks
   something new, then the product plan (SKILL Rules) for the milestone's capability when users see it and
   no milestone design doc has one yet): the milestone's slices not yet `done`, in dependency order, with
   ids (S<m>a, S<m>b… if missing) and each slice's worker tier (`sonnet-high` default;
   `sonnet-xhigh` if the slice hits SKILL's Hard/Risk bar). **Maximize parallelism**: slices
   with no dependency between them and no shared source files are **parallel** (if two slices only collide
   on a small shared type/migration, pull that contract into an earlier thin slice so both run in
   parallel). A milestone design doc already exists (a stopped run) → re-check it against the current
   code; slices its `Approved:` line lists that are still valid go to Build with no new gate (a Gemini worker
   tier written there or in `slices.md` not marked there as the user's pick becomes `sonnet-high`/`sonnet-xhigh` by the
   Hard/Risk bar: say so in one line); any other slice, or a substantial change, goes through review and the gate.
2. **One milestone design doc** `docs/design/<YYYYMMDD>-m<n>-<slug>.md` (let `<m-slug>` be `m<n>-<slug>`):
   the product plan (template D's line, once for the milestone; the slices' D leave it out), shared
   interfaces and migrations first, then template D per slice (including each slice's Worker tier and
   disjoint file list — none touching `docs/design/`), then the full-suite commands, Production steps and
   a Deferred section for the milestone's end, and the foundation lines it doesn't follow. Skip what the
   foundation already settled.
3. **One design review** (write `ls-files.txt` and `ast-grep` / `grep -rn` files to `/tmp/team/<m-slug>/`, then run
   `<RUN_AGENT> claude-opus-5-6-high team-reviewer` with template R; add the parallel
   `claude-opus-5-6-xhigh` risk reviewer per SKILL Rules: Parallel risk-lens format with `WaitMsBeforeAsync:
   500` if any slice is risky; a big
   milestone gets one `claude-opus-5-6-high` reviewer per group of slices; resolve any unchecked code paths in
   `## Not checked` and run Round 2 per SKILL Rules: When Round 2 runs), ≤2 rounds.
4. **Milestone gate**, then end your turn:
   ```
   ## Milestone M<n> — approval requested
   Design doc · product plan: its assumptions, or none (why) · implementer per slice (exact
   `claude · claude-sonnet-5-6 · high` default, Hard/Risk slices `· xhigh` with reason; you may change
   any slice's model or effort here) · any Gemini fallback (role, why) · slices in order (parallel fan-out waves marked), one line each · shared
   interfaces and migrations · risky slices · review: raised / accepted / rebutted / deferred · repo lines
   not followed (foundation, GEMINI.md, CLAUDE.md, guides), and why · design doc committed first, then
   each slice ends with a local commit of its own files (no push; a fix from the full suites, an `after`
   command or the milestone review gets one more) · full suites and a milestone review (or
   partial-run whole-diff review when ≥2 slices finish in this run) at the end ·
   post-review steps (applying migrations…): who, where ·
   stops and asks you only for: a Critical still contested after 2 rounds, a code review (a slice's or
   the milestone/whole-diff review's) not approved after 2 rounds (3 when what is left is shrinking and has a
   clear fix; a slice's small harmless leftovers go to the milestone's fix round and into the report), a merge conflict between parallel slices,
   full suites or an `after` command still failing after one fix, a substantial design change, a
   foundation change, a business call, a post-review step of yours, work beyond this list
   Reply "approve" or "go", "only S<n>" for one slice, or tell me what to change.
   ```
5. **Build (Streaming Parallel DAG)**, no further approvals:
   - **Commit design doc first so the milestone worktree stays clean**: record `Base: <HEAD before this
     commit>` (kept on a resumed run), `RunStart: <same Base on a fresh run; HEAD before this commit on a
     separate resumed run — set once per run, never overwritten when continuing inside the same run after
     a Change or a user post-review step>` (persisted in the header so it survives compaction), and
     `Approved: <date> (S…)` in `docs/design/<YYYYMMDD>-<m-slug>.md`, then commit that design doc locally
     once on the milestone branch (`git add docs/design/<YYYYMMDD>-<m-slug>.md && (git diff --cached
     --quiet || git commit -m "docs(m<n>): approve milestone design")`). This ensures child worktrees
     inherit the design doc, `git diff <Base>..HEAD` / `git diff <RunStart>..HEAD` include it, and no
     dirty tracked file ever blocks `git cherry-pick`!
   - Create one Orca Run (`orca orchestration run-create --objective "M<n>: <title>" --json`).
   - **Single ready slice (no other slice ready in parallel)**:
     - Start in `--worktree current <the slice tier's flags> --timeout-ms 120000 --json`
       and end your turn until Orca wakes you.
     - Once reviewed and locally committed, if the next step is a **single** dependent slice whose
       tier is what this worker **actually runs on** (agent, model and effort), send its spec via `orca orchestration send --to dispatch:<dispatch_id>
       --subject "Slice <next-id>" --body "Read and implement /tmp/team/<m-slug>/spec-<next-id>.md"
       --json`. If its tier differs (usual after a Gemini fallback or an escalation) or the next step fans out into ≥2 parallel slices, release
       the settled worker (`orca orchestration worker-release --dispatch <dispatch_id> --json`) before
       starting the new worker(s).
   - **Parallel slices (≥2 slices ready at once — up to 5 concurrent child worktrees)**:
     - Launch all ready slices (up to **5 at once**) in **one turn**, each in `--worktree new-child --name
       <m-slug>-<slice-id> --base-branch <milestone-branch> --setup run --agent claude --model
       claude-sonnet-5-6 --effort <high | xhigh> --timeout-ms 120000 --json` so the milestone
       worktree stays clean for streaming `git cherry-pick`; then **end your turn** (no polling).
   - **Streaming per-slice review**: as **each** slice settles (`worker_done`), immediately run `SKILL.md`
     Step 6 (`git status --porcelain -uall` scope check + `git add -N` + `<RUN_AGENT>
     claude-opus-5-6-high team-reviewer` + parallel `claude-opus-5-6-xhigh` risk reviewer if risky +
     `ponytail-review` + narrow DoD + fix/Round-2 rules) in that slice's worktree without waiting for
     slower sibling slices.
   - **Approved slice commit & streaming unblock**: commit locally **only** that slice's assigned files
     (verified via `git status --porcelain -uall`).
     - In the milestone worktree: stage the slice's files, its `slices.md` `done` update, and any
       `Deferred` addition in the milestone design doc together in one commit.
     - In a child worktree: commit the slice's files there, release its worker (`orca orchestration
       worker-release --dispatch <dispatch_id> --json`), `git cherry-pick` that commit into the clean
       milestone worktree (conflict → `git cherry-pick --abort` and stop), update `slices.md` (`done`) and
       any `Deferred` note in the milestone design doc, `git add` them and `git commit --amend --no-edit`,
       then `orca worktree rm --worktree path:<child>`.
   - **Post-review steps & dependency gate**: before one that reaches production, fix any open
     `→ milestone fix` items now (SKILL Rules: Rounds); the coordinator's → run them, then the commands marked
     `after <step>`; the user's → set `slices.md` to `done (apply pending: <step>)` in that commit and
     stop (`done (apply pending: …)` does **not** satisfy `depends on` — dependent slices wait until the
     user replies "done", the `after <step>` commands pass, and `slices.md` is committed as plain `done`,
     keeping existing `RunStart:`). If an `after <step>` command fails (not a base-commit/flaky failure
     per SKILL Rules: Tests): run one fix round in the milestone worktree (`sonnet-xhigh`),
     review the fix via `SKILL.md` Step 6 (including `git add -N`
     excluding `docs/design/`, template C + risk reviewer if risky, `## Not checked`, Round 2 staging/reset,
     and `ponytail-review`), stage all fix files (`git add -A -- . ':!docs/design/' && git add -u --
     docs/design/`) and commit locally, then re-run any needed post-review step and `after <step>`; still
     failing or stopped by SKILL Rules: Rounds → `git reset -q HEAD` and `Stopping` (slice stays `done (apply pending: <step>)`).
     Right after a slice reaches plain `done` and any sibling-file fix due now is in (SKILL Rules: Rounds), if any queued slice now has every dependency at plain
     `done` (and active workers < 5), launch it immediately before ending your turn!
   - **End of the run, every approved slice at plain `done`**: the coordinator starts the full suites once
     (`run_command` in the background when long-running) and — in the same parallel turn — runs the
     whole-diff review when **either** (a) every slice of the milestone is now `done` (full **milestone
     review** on `git diff <Base>..HEAD`), **or** (b) a partial run completed **≥2 slices** in this run
     (**partial-run whole-diff review** on `git diff <RunStart>..HEAD`, using the prompt below minus
     `Production steps` and `Stale docs`, which stay for the full milestone review); a 1-slice partial
     run skips it unless a full-suite fix runs. Write the diff, `git ls-files --cached --others
     --exclude-standard | sed "s|^|$PWD/|"`, and `ast-grep` / `grep -rn` of the changed names to
     `/tmp/team/<m-slug>/`, then run parallel `<RUN_AGENT>` `team-reviewer` calls (`WaitMsBeforeAsync: 500`
     in one turn), one per area — one for ≤30 files and ≤1,500 diff lines, else up to 3 (e.g. data and
     server code; screens and tests; docs and production steps) — with the prompt below, on
     `claude-opus-5-6-high`. When any reviewed slice is risky, run the data
     and server area (or the sole reviewer for ≤30 files and ≤1,500 diff lines) on `claude-opus-5-6-xhigh`
     instead of adding a separate risk reviewer: it runs **all** sections of the whole-diff prompt below
     (never omitting general sections since no separate standard reviewer covers its area) while also
     auditing the risky slices with the risk lens at `xhigh` depth. Check each reviewer's findings against
     the code as it returns and resolve any unchecked code paths in `## Not checked` per SKILL Rules before
     approving. Once the suites have finished too, one fix round takes the accepted findings, those marked
     `→ milestone fix` (full milestone only) and suite failures that need a fix (SKILL Rules: Tests): launch
     a worker in the milestone worktree (`sonnet-xhigh`), told which files the fixes may touch (the doc's
     Scope doesn't limit it) — apply any doc-only fixes the coordinator makes itself before exporting Round 2
     diffs (a foundation line changes here only to apply an `accepted` decision record; anything else: Change);
     run `git add -N` only on newly created `??` fix files (excluding `docs/design/`), write updated status,
     diff, ls-files, and refs files to `/tmp/team/<m-slug>/` (`git diff` = fix-only diff for
     `ponytail-review` and resumed Round 2 `<conversation_id>`; `git diff <Base>` for full milestone or
     `git diff <RunStart>` for partial milestone — without `..HEAD`, so the uncommitted fix is included —
     for Fresh-eyes Round 2 and for a 1-slice partial run), immediately `git reset -q HEAD` (leaving the fix
     unstaged), and run Round 2 per SKILL Rules: When Round 2 runs (resumed `<conversation_id>` on fix-only
     diff for small fixes with zero unchecked code; Fresh-eyes Round 2 with no `<conversation_id>` on full
     `git diff <Base>` / `git diff <RunStart>` + Round 1 summary + unchecked paths otherwise) on the
     whole-diff reviewers whose findings it fixes — the rest of it (`→ milestone fix` items, suite fixes)
     goes to the whole-diff reviewer of its area, or, in a 1-slice partial run where a full-suite fix ran, to
     a fresh `claude-opus-5-6-high` whole-diff template C reviewer on `git diff <RunStart>` (+ parallel
     `claude-opus-5-6-xhigh` risk reviewer per SKILL Rules: Parallel risk-lens format if risky; if Round 1
     returns `REQUEST_CHANGES`, temporarily stage the 1st fix with `git add -A -- . ':!docs/design/'`, run
     one follow-up fix, `git add -N` on new `??` files excluding `docs/design/`, rewrite
     `/tmp/team/<m-slug>/` files with fix-only `git diff` and combined `git diff <RunStart>`, run
     `ponytail-review`, `git reset -q HEAD`, and run Round 2 per SKILL Rules: When Round 2 runs and
     Rounds) — and `ponytail-review` runs on the fix-only `git diff`; then stage all fix and tracked doc-only
     files (`git add -A -- . ':!docs/design/' && git add -u -- docs/design/`) and make one local commit,
     which deletes the `→ milestone fix` items it fixed from `Deferred`, and re-run what SKILL Rules: Tests
     names (on rejection or stop, ensure `git reset -q HEAD` so the index stays clean).
     ```
     <Full milestone: "The finished milestone, reviewed whole" | Partial run (≥2 slices): "Partial milestone
     run (slices <S…> only — ignore unbuilt slices), reviewed whole">: worktree <path>, diff <its file:
     git diff <Base>..HEAD for full, git diff <RunStart>..HEAD for partial> and file list <its file>,
     design doc <path> (its Deferred section too), docs/design/foundation/. Slice reviews and passing
     tests are not evidence: check afresh. Your area: <area>; read outside it only to follow a rule or
     data it sets or changes. No tests, not even to check one thing: the full suites are running.
     ## Verdict: APPROVE | REQUEST_CHANGES
     ## Findings — most severe first: file:line, what is wrong, a real failure (input or state →
     wrong result), evidence; a design line that fails is a finding; unverified → say so
     ## Between slices — a rule one slice sets that another breaks; code, screens or jobs that read or
     write what the milestone changed but no slice touched
     ## Design vs build — missing or built differently: justified or not
     ## Deferred — in your area, each deferred item that should have been fixed: it can lose real
     data (not test data) or money, do something that can't be undone, cut someone off, expose private
     data or secrets, or show a real person something false ("this slice doesn't touch X" is no reason); <full milestone
     only:> skip items marked `→ milestone fix`
     <full milestone only; one reviewer — the docs area, or the only reviewer:>
     ## Production steps — what the built code needs to work in production (settings, secrets,
     schedulers, external setup), steps carried over in earlier design docs (docs/design/) included:
     each in this design doc's Production steps?
     ## Stale docs — CLAUDE.md, GEMINI.md, AGENTS.md, README, foundation lines this milestone made wrong
     ## Not checked
     Review only: no edits, no DB/MCP writes, no deploys, no tests (the coordinator runs them). Stop
     after 60 tool calls and list what you didn't check.
     ```
   - Without Orca: hand the user one slice spec at a time; they come back for its review.
6. **Stopping** (only the gate's stop items): start no new worker; let running slices the stop doesn't
   touch finish review and commit; wait for running reviewers; release settled workers (never on silence
   or idle alone); set the unfinished slice `blocked: <reason>` (commit that `slices.md` update if the
   milestone worktree is otherwise clean; its child worktree stays). Report with template T and end your
   turn — for a Change, its approval request (Change step 3) is the report. A code review stopped
   by SKILL Rules: Rounds stays uncommitted: the user picks one more round (a new worker: `sonnet-xhigh`, or after that one
   SKILL Escalation's choices, naming which spend Vertex credits, in that slice's worktree after releasing the prior dispatch), accept as is, or drop it (revert that
   slice's files; a child: `orca worktree rm --worktree path:<child> --force`); then the run continues
   with no new gate. The milestone/whole-diff review's fix stopped by the same rule stays uncommitted and
   every slice stays `done`: the user picks one more round, accepts it as is, or drops it (revert the fix's
   files; its `→ milestone fix` items become `dropped by the user`, named first in the report). Full
   suites or an `after` command still failing: committed slices stay `done`; the user picks one more fix
   round or accepts it as is (the report names the failing tests).
7. **Report**: one template T for the milestone (Gemini fallbacks first, then a line per slice: worker
   model, parallel wave, files, commit, review fixes, tests; then the full suites and the milestone/whole-diff
   review: raised / fixed / rebutted / deferred and why), then the message that starts the next milestone in a new
   agy conversation (SKILL Rules: One feature or milestone per conversation).

**Launch**: when the user sets `Stage: live`, write `/tmp/team/<slug>/ls-files.txt`, per-area `ast-grep` /
`grep -rn` refs, and per-area prompt files, then run parallel **`claude-opus-5-6-xhigh`** `team-reviewer`
calls via `<RUN_AGENT>` (`WaitMsBeforeAsync: 500`, 60 tool-call cap each) across the auth, customer-data,
and money code built so far (one reviewer per area; output sections: `## Verdict: APPROVE | REQUEST_CHANGES`,
`## Findings` with `file:line`, concrete exploit/failure path, and evidence, and `## Not checked`). Resolve
any unchecked auth/customer-data/money code paths in `## Not checked` before recording completion (verify ≤3
directly, or run one targeted follow-up reviewer per area; if >3 still remain, stop and report the partial
audit without marking the charter). Report any Gemini fallback (role, why). Turn its findings into fix slices, propose a Change for the safety rules
marked `Revisit when: launch` or recorded in design docs as not followed before launch, turn design docs'
`Deferred` items that only test data made safe into fix slices, and add `launch risk review: <date>` to the
charter.

## Change
Entered when a design, build or review shows a charter line or accepted decision is wrong (or a new
expensive decision is needed), or on `/team foundation change: …`.
1. A slice in progress that the change affects: `orca orchestration send --to dispatch:<dispatch_id>
   --subject "Stop" --body "Stop: the design is changing. Don't edit further; send worker_done with
   --outcome failed and the files modified so far." --json`, end your turn until it settles, then release
   it (`orca orchestration worker-release --dispatch <dispatch_id> --json`; never on idle alone); set the
   slice `blocked: <reason>`. Without Orca, ask the user to stop their session.
2. New decision record (`proposed`) superseding the old one; a charter edit gets a dated change line
   (the Neon coordinator drafts both; the user decides).
3. Review: parallel reviewer (`<RUN_AGENT> claude-opus-5-6-high team-reviewer`) + dedicated risk-lens reviewer
   (`<RUN_AGENT> claude-opus-5-6-xhigh team-reviewer`, separate `*-risk-req.md` per SKILL Rules: Parallel
   risk-lens format, `WaitMsBeforeAsync: 500`) on what the change touches; resolve `## Not checked` and run
   Round 2 per SKILL Rules: When Round 2 runs (≤2 rounds). Show it, with any Gemini fallback (role, why); end your turn.
4. Rejected → record `rejected`, charter edit reverted, slice back to its status. Approved → `accepted`,
   old record `superseded by NNN`; update affected `todo` slices; `done` slices built on the old
   decision get a rework slice ("S<k>: move S<n> to NNN").
5. Resume: revise the affected design-doc sections from what the worktree holds, review that change via
   `<RUN_AGENT> claude-opus-5-6-high team-reviewer` (+ parallel `claude-opus-5-6-xhigh` risk-lens reviewer with
   separate `*-risk-req.md` per SKILL Rules: Parallel risk-lens format if risky; ≤2 rounds), and commit the
   updated design doc on the milestone branch if inside a milestone run. Inside a milestone run the approved
   Change is the gate: continue at Build (keep existing `Base:` and `RunStart:` unchanged; a slice whose
   worker was released restarts with a new worker in its worktree). A feature shows gate G again.

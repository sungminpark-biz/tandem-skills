# /team: founded services

Part of the team skill: its Rules, Orca worker commands and templates (D, R, C, S, T) are in
`SKILL.md`, already loaded. `docs/design/foundation/` is **canonical** for what gets built: design docs
cite it and never override it; it changes only through **Change**. How the team works — who
implements, approval unit, review rounds and reviewers, how often and how widely tests run, reports —
belongs to this skill, not to the foundation, so a skill update reaches every service.
```
docs/design/foundation/
  charter.md                what the service is — the user's decisions
  decisions/NNN-<slug>.md   one expensive-to-reverse decision each
  slices.md                 milestones, their slices, status
```

## Found
1. **Inventory**: a foundation already exists → update it, don't recreate it. Read the existing docs,
   code and infra; one canonical place per decision (extract into the foundation, leave a pointer;
   whether to edit the user's docs is a charter question). Measure what exists, read-only.
2. **Charter** (the user decides; 1–2 pages). agy drafts it (SKILL Rules: Product plan), started
   with the inventory: template P asking, instead of P's sections, for the charter below (an existing
   charter: the changes to it; `Stage` and caps as questions unless measured) plus candidate
   milestones as user-visible capabilities. Claude corrects it against the inventory:
   ```
   One line: what, for whom · Who does what: core flows · Success / failure: observable signals ·
   Design caps: the scale to hold · Not doing · Stage: pre-launch | live (live = real users or
   customer data exist — in this service, or in another product on its database) · Open questions
   ```
   Every unknown is a question, never a guessed business decision: ask in batches of up to 4
   (AskUserQuestion, recommended option first). **Gate**: show one line, caps, non-goals, candidate
   milestones, open questions, who drafted it (agy, or Claude and why); end your turn. Go on only
   on "OK" / "approve" / "go".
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
4. **Milestone map** → `slices.md`, from the candidate milestones approved with the charter: Claude
   orders them (below) and names at the foundation gate any it merged, split, dropped or added. A milestone
   is one user-visible capability made of 2–4 slices; a slice is what one reviewer can review in one
   pass (roughly ≤30 files and ≤1,500 diff lines, ≤1 hour of worker time).
   M1 is a walking skeleton: the thinnest end-to-end path touching every decision once, outside
   production. Then order by risk (least-proven decision first), then value. Per slice: goal /
   decisions / scope (modules) / definition of done (SKILL Rules: Tests) / depends on / risk (money,
   auth; data-changing migration, except before launch). Status `todo` → `done` (reviewed and
   committed); `blocked: <reason>`. Detail M1 only.
5. **Review**: reviewer + risk reviewer with template R plus: contradictions (decision vs charter,
   decision vs decision, slice vs decision); a missing expensive decision, or a cheap one listed;
   over-building against the caps; a safety rule whose cost the stage doesn't justify; M1 really
   touches every decision; a slice too big. ≤2 rounds.
6. **Gate**, then end your turn:
   ```
   ## Foundation ready — approval requested
   Charter one line · decisions (one line each, + what review changed) · M1 slices, later milestones
   one line each (candidate milestones merged, split, dropped or added, and why) · review: raised / accepted / rebutted · contested (your call) · open questions
   Reply "approve" and I'll propose M1, or tell me what to change.
   ```
   Approved → decisions `accepted`, then a milestone run for M1.

## Milestone run
Entered for a milestone ("M5 진행해", `/team M5`) or a slice (that slice plus its unfinished
dependencies). **The foundation wins on what to build and on the safety rules that follow from its
decisions** (extra risk areas, database rules, what a test must check). **How the team works follows
this skill**: a foundation line that sets the implementer, approval unit, review procedure, test runs
or reports is not followed. Before launch, neither is a safety rule that guards only test data (not
users, money, secrets or external services). The gate names each such line ("015: Claude implements →
not followed: Orca worker"; a safety rule with its cost per slice) and the milestone design doc
records it; the user keeps one by saying so, or drops it for good with a Change. The user saying so in
the request ("you implement it") still wins.
1. **Plan** (≤10 minutes, parallel Explore agents per area, plus SKILL step 1's search of today's
   options when a slice picks something new, and the product plan (SKILL Rules) for the milestone's
   capability when users see it and no milestone design doc has one, started first): the
   milestone's slices not yet `done`, in
   dependency order, with ids (S<m>a, S<m>b… if missing). Slices with no dependency between them and
   no shared source files are **parallel**. A milestone design doc already exists (a stopped run) →
   re-check it against the current code; slices its `Approved:` line lists that are still valid go to
   Build with no new gate; any other slice, or a substantial change, goes through review and the gate.
2. **One milestone design doc** `docs/design/<YYYYMMDD>-m<n>-<slug>.md`: the product plan (template
   D's line, once for the milestone; the slices' D leave it out), shared interfaces and migrations first, then template D per
   slice, then the full-suite commands, Production steps and a Deferred section for the milestone's
   end, and the foundation lines it doesn't follow. Skip what the foundation already settled.
3. **One review** (template R; the risk reviewer if any slice is risky; a big milestone gets one
   reviewer per group of slices), ≤2 rounds.
4. **Milestone gate**, then end your turn:
   ```
   ## Milestone M<n> — approval requested
   Design doc · product plan: agy | Claude (why) | none, and its assumptions · implementer
   (one agent · model, never "A or B"; you may change it here) · slices in order (parallel
   groups marked), one line each · shared interfaces and
   migrations · risky slices · review: raised / accepted / rebutted / deferred · repo lines not
   followed (foundation, CLAUDE.md, guides),
   and why · each slice ends with a local commit of its own files (no push; a fix from the full
   suites, an `after` command or the milestone review gets one more) · full suites and a milestone
   review (or partial-run whole-diff review when ≥2 slices finish in this run) at the end ·
   post-review steps (applying migrations…): who, where ·
   stops and asks you only for: a Critical still contested after 2 rounds, a code review (a slice's or
   the milestone/whole-diff review's) not approved after 2 rounds (3 when what is left is shrinking and has a
   clear fix; a slice's small harmless leftovers go to the milestone's fix round and into the report), a merge conflict between parallel slices,
   full suites or an `after` command still failing after one fix, a substantial design change, a
   foundation change, a business call, a post-review step of yours, work beyond this list
   Reply "approve" or "go", "only S<n>" for one slice, or tell me what to change.
   ```
5. **Build**, no further approvals: first add `Approved: <date> (S…)`, `Base: <HEAD now>` (kept on a
   resumed run), and `RunStart: <HEAD now>` (same as `Base:` on a fresh run; updated to `HEAD` before
   this run's first slice on a separate resumed run — set once per run, never overwritten when continuing
   inside the same run after a `Change` or user post-review step — persisted in the header so it survives
   compaction) to the design doc's header; if the design doc is already tracked in git, commit that header
   update locally so no dirty tracked file blocks `git cherry-pick`. One Orca run for the milestone.
   - Dependent slices: one worker in the milestone worktree takes them one after another
     (`--terminal <handle>`), each with spec S naming its slice.
   - Parallel slices start once the slices they depend on are committed: one worker each, at most 3 at
     once, `worker-start --spec … --worktree new-child --name <slice-id> --base-branch <the milestone
     worktree's branch> --setup run --agent claude --model sonnet --timeout-ms 120000 --json` (Bash
     timeout ≥180000; another implementer: SKILL "Orca worker"). Its code review, `git diff --stat`
     and definition-of-done re-run happen in its child path.
   - Each slice gets SKILL step 6 (code review, re-run definition of done, `ponytail-review`; a large
     diff gets one reviewer per area; fixes to the same worker). The next slice's build doesn't wait
     for this review unless it depends on that slice.
   - Approved → commit locally exactly that slice's files: the union of its dispatches'
     `--files-modified`, checked against `git status --porcelain`. In the milestone worktree the same
     commit sets its `slices.md` line to `done` and holds any `Deferred` addition to a tracked design doc. In a child: commit the slice's files there, release its
     worker, `git cherry-pick` the commit into the milestone worktree, set its `slices.md` line to
     `done`, `git add` it (and any `Deferred` addition to a tracked design doc) and `git commit --amend --no-edit`, then `orca worktree rm --worktree
     path:<child>`. A conflict → `git cherry-pick --abort` and stop.
   - Post-review steps: before one that reaches production, fix any open
     `→ milestone fix` items now (SKILL step 6);
     Claude's → run them, then the commands marked `after <step>`; the user's → mark
     `done (apply pending: <step>)` and stop; on their "done", run the marked commands and continue (no
     new gate; keep existing `RunStart:`). If an `after <step>` command fails (not a base-commit/flaky
     failure per SKILL Rules: Tests): run one fix round in the milestone worktree, review the fix via
     `SKILL.md` Step 6 (including `git add -N` excluding `docs/design/`, template C + risk reviewer if risky,
     `## Not checked`, Round 2 staging/reset, and `ponytail-review`), stage all fix files (`git add -A -- .
     ':!docs/design/' && git add -u -- docs/design/`) and commit locally, then re-run any needed post-review
     step and `after <step>`; still failing or stopped by SKILL step 6 "After round 2" → `git reset -q HEAD` and `Stopping` (slice stays
     `done (apply pending: <step>)`).
   - End of the run, every approved slice committed: in one message Claude starts the full suites once
     (`run_in_background`, `timeout` 7200000) and — when **either** (a) every slice of the milestone is
     now `done` (full **milestone review** on `git diff <Base>..HEAD`), **or** (b) a partial run
     completed **≥2 slices** in this run (**partial-run whole-diff review** on `git diff <RunStart>..HEAD`,
     using the prompt below minus `Production steps` and `Stale docs`, which stay for the full milestone
     review); a 1-slice partial run skips it unless a full-suite fix runs — launches `team-reviewer`s on
     that diff, one per area — one for ≤30 files and ≤1,500 diff lines, else up to 3 (e.g. data and
     server code; screens and tests; docs and production steps) — with the prompt below. No separate risk
     reviewer: the data and server reviewer also reads the risky slices for that risk. Models: SKILL Rules
     (the docs area reviews Claude's writing: `sonnet`). Check each reviewer's findings against the code as
     it returns and resolve any unchecked code paths in `## Not checked` per SKILL Rules before approving.
     Once the suites have finished too, one fix round takes the accepted findings, those marked
     `→ milestone fix` (full milestone only) and suite failures that need a fix (SKILL Rules: Tests): a
     worker in the milestone worktree, told which files the fixes may touch (the doc's Scope doesn't limit
     it) — apply any doc-only fixes Claude makes itself before Round 2 (a foundation line changes here only
     to apply an `accepted` decision record; anything else: Change); run `git add -N` only on newly created
     `??` fix files (excluding `docs/design/`); run Round 2 on the whole-diff reviewers whose findings it
     fixes per SKILL Rules: Rounds (SendMessage on fix-only `git diff` for small fixes with zero unchecked
     code; a fresh reviewer on `git diff <Base>` for full milestone or `git diff <RunStart>` for partial
     milestone — without `..HEAD`, so the uncommitted fix is included — plus Round 1 summary and unchecked
     paths otherwise) — the rest of it (`→ milestone fix` items, suite fixes) goes to the whole-diff reviewer
     of its area, or, in a 1-slice partial run where a full-suite fix ran, to a fresh whole-diff template C
     reviewer on `git diff <RunStart>` (without `..HEAD`, so the uncommitted fix is included; + risk reviewer
     if risky; if Round 1 returns `REQUEST_CHANGES`, temporarily stage the 1st fix with `git add -A -- .
     ':!docs/design/'`, run one follow-up fix, `git add -N` on new `??` files excluding `docs/design/`, run
     `ponytail-review` on fix-only `git diff`, then — keeping that staged + `add -N` state intact through
     Round 2 so live `git diff` (Resumed) and `git diff <RunStart>` (Fresh-eyes) work simultaneously — run
     Round 2 per SKILL Rules: Rounds) — and `ponytail-review` runs on the fix-only
     `git diff`; then stage all fix and tracked doc-only files (`git add -A -- . ':!docs/design/' && git add
     -u -- docs/design/`, keeping untracked `docs/design/` excluded) and make one local commit, which deletes
     the `→ milestone fix` items it fixed from `Deferred`, and the re-runs SKILL Rules: Tests names (on
     rejection or stop, run `git reset -q HEAD` so no staged or `intent-to-add` entries linger).
     ```
     <Full milestone: "The finished milestone, reviewed whole" | Partial run (≥2 slices): "Partial milestone
     run (slices <S…> only — ignore unbuilt slices), reviewed whole">: worktree <path>, <`git diff <Base>..HEAD`
     for full | `git diff <RunStart>..HEAD` for partial>, design doc
     <path> (its Deferred section too), docs/design/foundation/. Slice reviews and passing tests are
     not evidence: check afresh. Your area: <area>; read outside it only to follow a rule or data it
     sets or changes. No tests, not even to check one thing: the full suites are running.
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
     ## Stale docs — CLAUDE.md files, README, foundation lines this milestone made wrong
     ## Not checked
     ```
   - Without Orca: hand the user one slice spec at a time; they come back for its review.
6. **Stopping** (only the gate's stop items): start no new worker; let running slices the stop doesn't
   touch finish review and commit; wait for running reviewers; release settled workers (never on idle);
   set the unfinished slice `blocked: <reason>` (its child worktree stays). Report with template T and
   end your turn — for a Change, its approval request (Change step 3) is the report. A code review stopped
   by SKILL step 6 "After round 2" stays uncommitted: the user picks one more round (a new worker in that
   slice's worktree), accept as is, or drop it (revert that slice's files; a child:
   `orca worktree rm --force`); then the run continues with no new gate. The milestone/whole-diff review's
   fix stopped by the same rule stays uncommitted and every slice stays `done`: the user picks one more
   round, accepts it as is, or drops it (revert the fix's files; its `→ milestone fix` items become
   `dropped by the user`, named first in the report). Full suites or an `after`
   command still failing: committed slices stay `done`; the user picks one more fix round or accepts
   it as is (the report names the failing tests).
7. **Report**: one template T for the milestone (a line per slice: files, commit, review fixes,
   tests; then the full suites and the milestone/whole-diff review: raised / fixed / rebutted / deferred and
   why), then the next milestone in one line. Start it only when the user
   says so.

**Launch**: when the user sets `Stage: live`, run one risk review of the auth, customer-data and money
code built so far (one reviewer per area, 60 tool-call cap each); resolve any unchecked auth/customer-data/money
code paths in `## Not checked` before recording completion (verify ≤3 directly, or run one targeted follow-up
reviewer per area; if >3 still remain, stop and report the partial audit without marking the charter). Turn
its findings into fix slices, propose a Change for the safety rules marked `Revisit when: launch` or recorded
in design docs as not followed before launch, turn design docs' `Deferred` items that only test data made
safe into fix slices, and add `launch risk review: <date>` to the charter.

## Change
Entered when a design, build or review shows a charter line or accepted decision is wrong (or a new
expensive decision is needed), or on `/team foundation change: …`.
1. A slice in progress that the change affects: `orca orchestration send --to dispatch:<ctx_id>
   --subject "Stop" --body "Stop: the design is changing. Don't edit further; send worker_done with
   --outcome failed and the files modified so far." --json`, wait for it to settle, release it (never
   on idle); set the slice `blocked: <reason>`. Without Orca, ask the user to stop their session.
2. New decision record (`proposed`) superseding the old one; a charter edit gets a dated change line
   (Claude drafts both; the user decides).
3. Review: reviewer + risk reviewer on what the change touches, ≤2 rounds. Show it; end your turn.
4. Rejected → record `rejected`, charter edit reverted, slice back to its status. Approved → `accepted`,
   old record `superseded by NNN`; update affected `todo` slices; `done` slices built on the old
   decision get a rework slice ("S<k>: move S<n> to NNN").
5. Resume: revise the affected design-doc sections from what the worktree holds, review that change
   (≤2 rounds). Inside a milestone run the approved Change is the gate: continue at Build (keep existing
   `Base:` and `RunStart:` unchanged; a slice whose worker was released restarts with a new worker in its
   worktree). A feature shows gate G again.

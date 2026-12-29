# tandem-skills

**agy plans. Claude designs and reviews. A worker builds — Claude Sonnet, or another agent you name.** Agent-team skills for Claude Code.

[한국어 README](README.ko.md)

Like a tandem bicycle: one rider steers, the other pedals. Open Claude Code in your repo, type
`/team <task>`, and you get:

```
Antigravity CLI (agy) drafts the product plan — flows, policies, edge cases, open business questions
  (headless and read-only, only when users see the change); you answer its business questions
  → Claude drafts the design
  → a read-only Claude reviewer tries to break it (reads the repo, cites file:line);
     a second, risk-focused reviewer joins for money and auth (after launch also
     data-changing migrations and customer data)
  → Claude rebuts or accepts each point with evidence, revises the doc   (≤2 rounds)
  → ★ you approve the design ★
  → a worker implements: Claude Sonnet, or another Orca agent you name such as agy
     (a supervised Orca worker in its own terminal tab)
  → the reviewer checks the diff against the design, Claude re-runs the tests,
     ponytail-review hunts over-engineering                                  (≤2–3 rounds)
  → the same worker fixes → report
```

Starting a whole service from scratch? `/team foundation <service>` first settles the charter, the
decisions that are expensive to reverse and a milestone map — then it is built a milestone at a time:
one design, one review and one approval per milestone, its slices built back to back.

No MCP, no daemon, no scripts: two `SKILL.md` files, one reviewer subagent and one read-only planner agent for agy. The implementer runs as
an [Orca](https://github.com/stablyai/orca) worker; without Orca, you implement the approved design in
`claude --model sonnet` and come back for the review.

> Earlier versions paired Claude with Grok (Grok implemented and cross-reviewed). That setup is in the
> git history up to `5e159ff`.

## Why

An agent that designs, builds and grades its own work in one context finds few of its own mistakes.
This splits the roles: the driver (your interactive Claude Code session, with your MCP servers, web
search, project memory — and you) designs; a reviewer with a fresh context, no edit rights and an
explicit job to disagree attacks the design; you approve it before any code is written; a separate
worker implements it; and the code is checked against the design by a reviewer on a different model
from the one that wrote it.

## What's inside

| Skill | What it does |
|---|---|
| `/team` | Feature: the product plan → design → adversarial review → approval → implement → code review loop above. Foundation: charter → decision records → milestone map → review → approval. Milestone run: one design and one approval per milestone, then its slices built and reviewed back to back, then one review of the whole milestone |
| `/debate` | Claude drafts, a read-only critic on a different model (Sonnet when the driver is Opus) attacks it in rounds, Claude verifies each point against the code and reports the consensus. Used stand-alone for design decisions |

## Requirements

- [Claude Code](https://code.claude.com) (`claude` on PATH, logged in; tested range below)
- [ponytail](https://github.com/DietrichGebert/ponytail) in Claude Code — `/team` refuses to start
  without it (see Install)
- [Orca](https://github.com/stablyai/orca) for the supervised worker with a visible terminal
  tab. Without it, you run the implementation yourself in `claude --model sonnet` and come back for
  the review; design, review and foundation mode work without it.
- Recommended: [Antigravity CLI](https://antigravity.google) (`agy` on PATH, signed in so it runs
  without a prompt) for the product plan. Without it, or when it fails, Claude writes the plan and the
  gate says so. The planner sends what it reads of your repo to Google
- Recommended: the [context7](https://github.com/upstash/context7) plugin, for the design's currency
  check (`/plugin install context7@claude-plugins-official`, then log in once with `/mcp`). Before
  designing, `/team` checks that context7 and the project's database MCP are connected and asks you to
  authenticate one that isn't
- Optional (zero overhead on `/team`):
  - [ast-grep](https://github.com/ast-grep/ast-grep) (`brew install ast-grep`) — structural AST search
    used before `grep` for symbol/call-site lookups in surveys and review refs
  - [Plannotator](https://github.com/backnotprop/plannotator) (`--minimal` CLI binary, no auto-hooks) —
    run manually as `plannotator annotate docs/design/<file>.md` or `plannotator review` when you want
    browser inline annotations on a long design doc or diff
  - Frontend on-demand skills ([modern-web-guidance](https://github.com/GoogleChrome/modern-web-guidance),
    [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills) `react-best-practices` and
    `web-design-guidelines`) under `~/.agents/skills/` — loaded only on UI work, never slowing backend runs

Tested with Claude Code 2.1.273–2.1.286 (Claude Opus 5 / 5.5 driver, Sonnet 5.5 workers), Orca
1.4.204–1.4.220 and Antigravity CLI 1.5 on macOS.

## Install

```bash
git clone https://github.com/sungminpark-biz/tandem-skills.git
cd tandem-skills && ./install.sh          # copies into both ~/.claude/ and agy's ~/.gemini/config/
# or: ./install.sh --link                 # symlink, so `git pull` updates in place
# or: ./install.sh --claude / --agy       # install for one CLI only
```

ponytail (required; bundled automatically for agy, install via plugin in Claude Code):
```
/plugin marketplace add DietrichGebert/ponytail
/plugin install ponytail@ponytail
```

Check: open a new Claude Code or agy / Orca IDE session and type `/team` or `/debate`. `--claude`
also installs `team-planner`, the read-only agy agent Claude's `/team` starts for the product plan
(`agy agents` lists it). `--agy` installs the agy copy of the skills into `~/.gemini/config/`
(Gemini coordinates on Vertex AI, Claude reviews and builds on your Claude subscription — verify with
`~/.gemini/config/skills/team/run-agent.sh --preflight`), with read-only `team-reviewer` and
`team-survey` agents that have no shell: the coordinator writes the diff, `ast-grep` / `grep -rn`
references and absolute-path file list for them. Coming from the old Gemini CLI copy: `install.sh` no longer touches
`~/.gemini/skills`, `~/.gemini/agents` or `~/.gemini/policies`; delete what you don't use.

## Usage

### Feature (the default)

Inside an Orca worktree, in Claude Code:

```
/team Add refresh-token rotation to the auth service
```

Claude will:
1. start agy in the background (`agy -p --agent team-planner`, an agent with only file reads and web
   search) to draft the product plan — flows, policies and edge cases, how other products
   do it, what isn't built, open business questions — while it surveys the code (parallel Explore
   agents on Sonnet for a broad codebase); ask you the plan's business questions that change scope;
   then write `docs/design/<date>-<slug>.md` (the plan as decided, scope, signatures, order,
   definition of done, what is not built). A refactor or other change users don't see has no plan
2. get an adversarial review from the read-only `team-reviewer` subagent (critical / missing /
   ambiguous, and what ponytail's ladder would cut, with evidence) — plus a risk reviewer for money and
   auth, and after launch for data-changing migrations and customer data — check each item against the
   code, and revise the doc, rebut, or defer, with its reason, what can't do real harm
3. **stop and show you a summary — nothing is implemented until you say "approve"**
4. spawn the worker in Orca (`worker-start --spec … --agent claude --model sonnet`, or
   `--agent antigravity` (agy), `--agent codex` and the like when you named another agent — it runs
   its own configured model), which writes the
   code with ponytail inside the design's scope, and answer its questions
5. review the diff (a spec check: missing, unrequested, implemented-but-wrong, each quoting the
   design, or a design line that itself fails in a real case; an adversarial `Break it` pass for
   boundaries/ordering, failure state/concurrency, and callers or CSS cascade/layout outside the diff;
   a test check: each new test fails with the change reverted, uses real input, and asserts real
   behaviour), re-run the definition of done itself rather than trusting the worker's report, run
   `ponytail-review`, and dispatch fixes to the same worker until approved (max 2 rounds, a third when what is left is
   shrinking and has a clear fix), then run
   the full test suites once (with a fresh whole-diff re-check if a full-suite fix round runs)
6. report: first whether each goal of your request was met (met / partly / not, with evidence), then
   what the review changed, files touched, tests, production steps left to do, deferred findings

Say "you implement it" and Claude writes the
code itself instead of a worker; the review step stays the same. `sonnet` is an alias, so the worker
follows the newest Sonnet.

To implement with another agent Orca can launch, say so in the request or at the gate ("implement with
agy"); it holds for that feature or milestone run, and its code is reviewed by Opus. Its spec tells it
to read the repo's CLAUDE.md files, which such agents don't load on their own. A worker stuck on
one model step for two waits in a row (some agents have no model timeout) is stopped and restarted once
in the same worktree.

No Orca? Claude still does steps 1–3, then tells you to implement the design in
`claude --model sonnet` and come back for the review.

ponytail is part of the workflow: its ladder (needed at all? → reuse → stdlib → native → one line)
shapes what the design proposes and how the code is written, and its `ponytail-review` delete-list
runs in every code review, filtered by Claude. Its always-on mode can stay on; where it clashes with
the team process, the team rules win — every design-doc section is written in full, approval gates are
never skipped, and the implementer asks before cutting anything the design specifies.

### Foundation (a service from scratch)

In Claude Code:

```
/team foundation B2B wholesale marketplace where sellers and buyers trade over their own messengers
```

Claude will:
1. have agy draft the charter — who, core flows, success/failure signals, design caps,
   non-goals, candidate milestones as user-visible capabilities — correct it against the code and
   write `docs/design/foundation/charter.md`. Every unknown becomes a question for you; business calls are yours
2. write one record per expensive-to-reverse decision (`decisions/NNN-<slug>.md`: data model,
   identity, integrations, money flow, runtime…) with the options it rejected and a dated source
3. write `slices.md`: milestones of 2–4 slices each, M1 a walking skeleton that touches every
   decision end to end, then ordered by risk; a slice is what one reviewer can check in one pass
4. get the reviewer's and the risk reviewer's adversarial review of the whole foundation
   (contradictions, missing or misplaced decisions, over-engineering against the design caps)
5. **stop for your approval**, then propose M1

Then build it a milestone at a time: `/team M3` (a milestone or slice name). When users see the
milestone, agy plans it first. Claude writes one design doc for the whole milestone (the plan and
shared interfaces first, then each slice), gets it reviewed once, and you approve once. The slices
are then built back to back: one worker takes dependent slices one after another, independent slices
get their own worker in a child worktree in parallel, and every slice gets its code review and a
local commit. When the last slice is in — or when a partial run finishes ≥2 slices — the full suites run and, at the same time, up to three fresh
reviewers read the whole diff — what lies between slices, design lines that fail, deferred
findings, and on a finished milestone the steps production needs and docs it made stale — and accepted findings get one fix round.
Small harmless leftovers of a slice's review don't stop the run: they go to the finished milestone's fix
round and into the report, and are fixed before anything reaches production. You get one report at the end; the run stops early only for a contested Critical, a code review still
open after 2 rounds (3 when what is left is shrinking and has a clear fix), tests still failing after a fix, a foundation change, a business call, or work
beyond the list.

Foundation docs are canonical for what gets built, and for the safety rules that follow from it (say,
"messages go only to test numbers until launch"): feature designs cite them and never override them.
Before launch the data is test data, so these rules stay cheap: each states what it costs per slice,
and one that guards only test data is named at the gate and not followed. How the team works — who
implements, approvals, reviews, how often tests run, reports — always follows the skill, so an update
to the skill reaches every service; a foundation line that tries to set it is named at the gate and
not followed, and so is one in CLAUDE.md or a guide it links. If a slice proves a decision wrong,
the slice stops, a superseding decision record is written, reviewed and approved, and then the slice
resumes.

### Just a debate

```
/debate Should we move session storage from Redis to Postgres?
```

### Antigravity CLI (`agy`) — Gemini coordinates, Claude reviews and builds (`agy/`)

`./install.sh --agy` (or `./install.sh`) installs the `agy/` edition into `~/.gemini/config/` for Antigravity CLI in Orca IDE:
- **Built to spend fewer Vertex credits:** Gemini 4 Neon coordinates and designs and Gemini 4 Hydrogen surveys, both on Vertex AI; Claude Opus 5.6 reviews (`high`, plus `xhigh` with a risk lens for money, auth and data) and Claude Sonnet 5.6 builds (`high`, `xhigh` for Hard/Risk units, escalations and post-integration fixes), both on your Claude subscription. Needs `claude` on PATH, logged in with a subscription, and the ponytail plugin in Claude Code for the workers.
- **Gemini fallback:** when Claude is logged out, out of usage, times out or keeps failing to answer, or you ask for Vertex only, Gemini takes over that role (Neon reviews; Hydrogen or Neon builds), and the gate and the report say which role and why. Failed code never moves to a Vertex worker without asking you.
- **`/debate`:** the critic is Claude Opus 5.6 through the same script, with Neon only as the fallback.
- **One feature or milestone per conversation:** every call re-reads the whole conversation, so the coordinator was the largest Vertex cost. A run ends with the message that starts the next one in a new conversation.
- **Billing guardrails:** `run-agent.sh` runs Gemini only with `GOOGLE_GENAI_USE_VERTEXAI=true`, `GOOGLE_CLOUD_PROJECT` set, no `GEMINI_API_KEY` / `GOOGLE_API_KEY`, and a Neon or Hydrogen default model; it runs Claude only on a subscription login, with API-key, gateway and cloud-provider variables removed.
- **Parallel Orca child worktrees, `## Not checked` gate & fresh-eyes Round 2:** feature designs split disjoint file scopes into parallel implementation units (`U1..Uk`, up to 4 concurrent child worktrees integrated uncommitted into `current` via `git add -N` + `git diff --binary` + `git apply --check`), and milestone runs fan out up to 5 independent slices concurrently after a thin committed contract slice. Multi-unit features and ≥2-slice partial (or full) milestone runs trigger a fresh integrated whole-diff review in parallel with full suites (splitting by area above 30 files or 1,500 diff lines; 45/60 tool-call caps), and a full-suite fix round triggers a fresh whole-diff re-check after the fix before re-running failed/affected tests (single-unit features with passing suites add zero extra rounds); unchecked code paths in `## Not checked` block approval until verified or closed, and substantial Round 1 fixes (≥100 diff lines, ≥3 files, or unchecked code) automatically run Round 2 as a fresh-eyes whole-diff sweep instead of a narrow patch-only re-check.
- **Exact-model read-only subprocesses (`run-agent.sh`):** headless `claude -p --safe-mode` with only Read, Grep, Glob and WebSearch, or headless `agy --agent <team-reviewer|team-survey>` with its read-only tool list; Orca parent hooks are stripped from both.

## Design quality bar

The design step is held to four rules, and the adversarial review checks each of them:
reuse before rewrite (inventory existing assets first), current as of today's date (anything new the design picks is searched on the web and in official
docs, not recalled — the model's memory has gaps; cite the platform's current recommendation; prefer platform primitives over hand-rolled auth/queues/cron),
measured not guessed (read-only DB/infra numbers; a new service uses its charter's design caps), and
no over-engineering (every component justified against measured scale; the doc lists what was
deliberately not built).

## How the safety works

| Piece | Mechanism | Effect |
|---|---|---|
| Reviewers and the debate critic | `team-reviewer` subagent: `Write`, `Edit`, `NotebookEdit` disallowed | No edit tools; they read the repo and run commands (their Bash isn't sandboxed — see Limitations) |
| Planner | agy headless as `team-planner`, an agent whose only tools are file reads and web search; an unknown agent name is an error, not a fallback | No edits, no shell, no MCP tools; it gets the repo's file list as a file |
| Worker | Orca worker spec: the design's scope of change, "do not commit", questions through Orca's `ask` | Changes stay inside the approved scope, uncommitted, for review |
| Approval gates | skill rule | The driver must end its turn and wait after the design (and the foundation) is final |

Other details that came out of real runs:
- The design method says "write the skeleton first, then fill in" and caps the survey at 10 minutes —
  Opus at high effort will otherwise explore for 20+ minutes before writing a word.
- Tests run narrow per slice (what the change touches, once) and full once at the end: in real runs,
  full suites after every slice and "3 times in a row" checks took a large share of a milestone.
- Reviewers don't re-run the tests Claude runs: in real runs every code review ran tests, mostly the
  ones Claude had just run (about a minute each), and one ran the whole unit suite for 18 minutes. A reviewer still runs a test to
  check one thing, such as a test failing on a copy with the change reverted.
- Slice reviews check one slice against the design, so a mistake in the design or between slices
  passes them all. In a real run a fresh whole-milestone review caught several (a design rule missing
  a condition, an untouched function a slice changed the meaning of, a finding deferred by slice
  boundary, missing production steps) in about 12 minutes; the full suites take 23–35, so it runs
  alongside them.
- A worktree that is only behind the branch the work will merge into (nothing of its own) moves onto
  it before the survey. In a real run it sat 93 commits behind main until after approval: a reviewer
  found main-only facts only in round 2, and the production steps rewritten for them went unreviewed.
- The reviewer is a custom subagent, not the built-in `Plan` agent: `Plan` is one-shot (no agent ID),
  so a second review round can't reach it, and it skips `CLAUDE.md`.
- Orca types its `You have N orchestration message…` notices into the driver's terminal as user turns;
  the skill tells the driver to keep answering in your language.

## Limitations

- The product planner is agy; its plan is a draft that Claude checks against the code, and
  every technical choice stays Claude's.
- Reviewer and critic are Claude models; the worker is Claude Sonnet unless you name another agent.
  The code review always crosses models (Opus reviews Sonnet's or another agent's code, Sonnet reviews
  Claude's own). In the `agy/` copy Claude Opus reviews Claude Sonnet's code, so
  standard and risk reviews share a vendor with the author. How much a run saves in Vertex credits, and
  how fast it uses up a Claude plan, hasn't been measured on a full run yet.
- Long runs get compacted. Claude Code re-attaches only about the first 5,000 tokens of a skill; the
  skill tells the driver to re-read it after a compaction (in agy through its description). Like the
  gates, that is model compliance.
- A non-Claude implementer has not been through a full milestone run yet. It must run unattended: an
  agent that stops for confirmation prompts or whose login expires mid-run needs a human.
- The reviewer's Bash isn't sandboxed; "review only, no writes to databases or external services" is a
  prompt rule. Check your Claude Code allow rules for anything that reaches production.
- Approval gates are a model-compliance property, not a hard block.
- The supervised worker needs Orca; without it you run the implementation yourself in
  `claude --model sonnet`. Design, review and foundation mode work anywhere.
- Milestone runs as described here (one design per milestone, parallel slices in child worktrees)
  haven't had a full run yet — watch the first one.
- The milestone review has not run as written yet: it was tried once by hand, after a milestone had
  been reported done.
- A worker can park on a prompt only a human can answer (plan-mode entry, a question card). The skill
  detects it through `worker-show`'s `agentWait` and answers it, but watch the tab.
- Orca (since late September 2026) pre-trusts the folder wherever it starts an agent; on older Orca a
  Claude worker in a new worktree exits at the folder-trust prompt.

## Layout

```
skills/
  team/SKILL.md          routing, rules, feature flow, Orca worker commands, templates (Claude Code)
  team/foundation.md     found / milestone run / change   (read only for those routes)
  debate/SKILL.md        the debate loop (Claude Code)
agents/
  team-reviewer.md       read-only, resumable reviewer / critic subagent for Claude Code
agy/
  skills/team/           /team skill, foundation.md, and run-agent.sh for Antigravity CLI (and Orca IDE)
  skills/debate/         /debate skill adapted for agy
  skills/ponytail/       ponytail skill bundled for agy
  skills/ponytail-review/ ponytail-review skill bundled for agy
  agents/team-reviewer.md reviewer / critic agent for agy: file reads and web search only
  agents/team-survey.md   parallel repo explorer for agy's /team: file reads only
  agents/team-planner.md  product planner Claude's /team starts in agy: file reads and web search only
install.sh
CLAUDE.md                rules for editing this repo: ports, what survives a compaction
```

## License

MIT

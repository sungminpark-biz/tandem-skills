---
name: debate
description: >-
  Debate loop with a read-only critic on Claude Opus (subscription). The coordinator drafts (a design,
  plan or implementation), the critic attacks it with evidence and alternatives,
  the coordinator rebuts or accepts each point with evidence, repeats, then reports the consensus
  to the user. Use immediately when the user says "/debate", "debate", "have the AIs debate",
  "second opinion", "cross-review", "discuss and get a better result". Also use unprompted for:
  non-trivial design/architecture decisions, changes affecting payments/DB/customers, contested
  trade-offs, and a final review after an implementation (not work a /team run built: /team
  re-checks that). Not for simple questions, typo fixes, or
  obvious one-line changes.
---

# /debate — Coordinator drafts, a read-only critic attacks

**Language:** write to the user in the language of their own messages (Korean if they write Korean),
including the step-6 report and its headings. This file and the critic's output being in English
doesn't change that.

Purpose: the driver and a read-only critic on another model argue the same proposal on evidence, back and
forth, to produce something better than either alone. The user sets nothing up and only receives the
result.

## Roles

| | Coordinator (agy, the driver) | Critic (`team-reviewer` on Claude Opus) |
|---|---|---|
| Rights | edit, run, final synthesis | **no edit tools, no shell** (file reads and web search only; no tests) |
| Role | drafts, verifies, rebuts/accepts, applies consensus | reads the repo directly and objects, proposes, asks — with evidence |

## Tool

The critic is Claude Opus 5.6 on the Claude subscription (no Vertex credits), run by /team's script. Run it
in the background (`WaitMsBeforeAsync: 500`), always from the same folder, and wait for the notification:
```bash
~/.gemini/config/skills/team/run-agent.sh claude-opus-5-6-high team-reviewer \
  /tmp/team/<slug>/debate-r<N>-req.md /tmp/team/<slug>/debate-r<N>.json [<conversation_id>]
```
Later rounds pass the `conversation_id` the script printed, only to the model that printed it. Exit codes:
- 3 (conversation gone) → the same round without the id. 1 → once more, without the id.
- 75 (Claude login, usage limit, timeout), or 1 again → that round on `gemini-4-neon-high`, without the id
  (after a timeout with `TEAM_AGENT_TIMEOUT_SEC=1800`). It spends Vertex credits and isn't cross-model: say
  so in one line then and in the report. Next round: Opus first, without the id, unless its limit message
  gave a reset time that hasn't come yet.
- 2 → the prompt file is missing, empty or over 200 KB: fix it and rerun. Any other reason, or Neon fails
  too → stop, tell the user the printed reason and report the rounds that finished.

Never use another agent or `invoke_subagent` as the critic: it can write, or it runs on Vertex.
It has no shell (file reads and web search only): write the material it must check into
`/tmp/team/<slug>/` (`git ls-files`, diffs) and name those files in each round's prompt.
- Keep every round's prompt self-contained: the proposal, the current draft, the accepted/rebutted
  summary of prior rounds and round 1's `Requirements` block. A diff goes in as a file path, never inline.
- Keep the full transcript per round in `/tmp/team/<slug>/debate-log.md` (`<slug>`: a short
  kebab-case name for the topic).

## Procedure

### 0. Frame the question + draft
Write the user's request as a one-paragraph **proposal**. For code work, draft first (a decision list
for a design, the actual diff for an implementation). Never just ask "what do you think?" without a
draft — the debate converges only when there is something to attack.

### 1. Round 1 prompt
```
You are a senior engineer and critical co-designer for this repository. Repository path: <cwd>
Proposal: <proposal>
My draft:
<decision list, or the path of the diff file>
Relevant files: <paths — read them yourself and cite evidence>

Requirements:
- Actually read the files and cite evidence (file:line). Mark guesses as guesses.
- Review only: do not edit files; no DB/MCP writes, no deploys, no tests (I run them).
- Use this format:
  ## Agree
  ## Disagree (evidence for each item)
  ## Alternatives (concrete, and why better)
  ## Questions (information needed to judge)
  ## Not checked (code you needed but didn't read)
  ## Verdict: agree | conditional agree (state conditions) | disagree
- Also judge: is anything here a rewrite of an asset that already exists? a hand-rolled version of
  something the platform provides as of today? over-engineered for the measured scale? unmeasured?
- Stop after 45 tool calls.
- Don't be polite; if something is wrong, say so. Answer in the user's language.
```

### 2. Examine the critic's response (the core — never accept on authority)
For each objection/alternative, **check the code/docs directly** and judge:
- Correct → accept, revise the draft
- Wrong → rebut with evidence (file:line, test result, observed behavior)
- Needs checking → actually check (grep, run tests) before judging
Answer the critic's questions. If you don't know, say so. Read what it lists under `## Not checked` yourself
when the conclusion rests on it.

### 3. Round N (same command; the `conversation_id` per Tool)
Include the proposal, revised draft, and the delta from the previous round:
```
Accepted: <item> → draft changed like this: <change>
Rebutted: <item> — evidence: <file:line / result>
Answers: <answers to your questions>
Please also check: <specific spots to look at>
<round 1's Requirements block>
Update your verdict.
```

### 4. Stop conditions (whichever comes first)
- The critic's verdict is **agree** with no new objections
- Max rounds reached — default **3** ("go deep" → 5, "keep it light" → 2)
- The remaining disagreement is a **business judgment** the code can't settle (cost, customer
  impact, operating policy) → stop and hand it to the user

### 5. Apply consensus + final review
Apply the consensus to the design/code. For implementation work, write `git diff` to a file afterwards and run
**one final review round** ("check only whether this diff reflects the consensus exactly, and
regression risk").

### 6. Report to the user (once)
```
## Consensus
- key decisions as bullets

## What the debate changed  ← this is the value: what improved vs the draft
- draft: … → consensus: … (critic's point: …, evidence: …)

## Unresolved (only if any)
- issue / Coordinator's position + evidence / critic's position + evidence / why the user must decide

N rounds · critic: Claude Opus 5.6 (or: Neon in round N, why)
```
Show `/tmp/team/<slug>/debate-log.md` if the user asks "show me the debate".

## Rules
- Don't interrupt the user mid-debate. Report once at the end. Exception: the business-judgment
  case in step 4.
- The critic's claims are accepted only after verification. The coordinator's claims aren't pushed
  without evidence either.
- Only the coordinator edits and runs things. Never tell the critic to "fix it".
- No verification that writes to production databases or external services (reads only).
- Keep round prompts self-contained.
- If the critic returns no `## Verdict:`, run it once more on the same model with its `conversation_id`,
  requiring the verdict. If that fails too, continue without it and say so in the report.

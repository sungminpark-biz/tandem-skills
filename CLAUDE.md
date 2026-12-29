# Editing this repo

- Every skill and agent file under `skills/` and `agents/` has an Antigravity CLI (agy) port under
  `agy/`, and `README.md` has `README.ko.md`. A change to one goes to its pair in the same commit, or
  the commit message says `no-port: <why>`. `agy/agents/team-planner.md` has no Claude pair (it is the
  agy agent that Claude's /team starts for the product plan), and `agy/skills/team/run-agent.sh` +
  `agy/agents/team-survey.md` have no Claude pair (they run agy's /team reviews and /debate critic on the Claude subscription
  and its surveys on Vertex AI, each on an exact model). `run-agent.sh` passes the body of
  `agy/agents/team-reviewer.md` to Claude too, so that file must stay true for both. After changing
  `run-agent.sh`: `python3 tests/test_run_agent.py` (fake CLIs, no model calls).
- agy's agents (`team-reviewer`, `team-planner`, `team-survey`) have no tool that writes files or runs
  commands (file reads, web search): a change that needs git or grep output gives it to them as files.
- After a context compaction Claude Code re-attaches only about the first 5,000 tokens of a skill (the
  team skill measured ≈2.5 bytes per token). Keep the re-read paragraph and the safety rules
  (approval, test data, messages and payments, review) in the first 11 KB of `skills/team/SKILL.md`
  (`head -c 11000`), and the re-read line in `agy/skills/team/SKILL.md`'s `description`; what falls past 11 KB comes back
  only through the re-read.
- A change that makes `skills/team/` or `agy/skills/team/` bigger says in the PR/commit body how many
  bytes it adds and what it removed.
- The repo is public: no service names, customer data, GCP project IDs or one project's rules in the
  skills.

"""Checks run-agent.sh against fake `claude` and `agy` executables: python3 tests/test_run_agent.py"""
import json
import os
import pathlib
import subprocess
import tempfile

REPO = pathlib.Path(__file__).resolve().parent.parent
RUNNER = REPO / "agy/skills/team/run-agent.sh"
FAKE = '''#!/usr/bin/env python3
import json, os, pathlib, sys
name, args = pathlib.Path(sys.argv[0]).name, sys.argv[1:]
if args[:2] == ["auth", "status"]:
    if os.environ.get("ANTHROPIC_API_KEY"):
        sys.exit("auth status must run in the cleaned environment")
    once = os.environ.get("FAKE_AUTH_FAIL_ONCE")
    if once and not os.path.exists(once):
        open(once, "w").close(); sys.exit("hiccup")
    print(os.environ.get("FAKE_AUTH") or json.dumps({"loggedIn": True, "authMethod": "claude.ai", "apiProvider": "firstParty"}))
    sys.exit()
stdin = sys.stdin.read() if name == "claude" else ""
json.dump({"name": name, "args": args, "stdin": stdin, "env": dict(os.environ)}, open(os.environ["FAKE_LOG"], "w"))
mode = os.environ.get("FAKE_MODE")
if mode == "limit":
    print(json.dumps({"is_error": True, "result": "You've hit your limit"})); sys.exit(1)
if mode == "limit0":
    print(json.dumps({"is_error": True, "result": "You've hit your limit"})); sys.exit(0)
if mode == "nosession":
    sys.stderr.write("No conversation found with session ID: x"); sys.exit(1)
if mode == "plain":
    print("Claude usage limit reached"); sys.exit(1)
if mode == "status429":
    print(json.dumps({"is_error": True, "result": "API Error", "api_error_status": 429})); sys.exit(1)
if mode == "nosession0":
    print(json.dumps({"is_error": True, "result": "No conversation found with session ID: x"})); sys.exit(0)
if mode == "overloaded":
    print(json.dumps({"is_error": True, "result": os.environ.get("FAKE_ERROR", "API Error: 529 Overloaded")})); sys.exit(1)
if mode == "slow":
    import time; time.sleep(5)
if name == "claude":
    print(json.dumps({"is_error": False, "result": os.environ.get("FAKE_RESULT", "## Verdict: APPROVE"), "session_id": "c1", "duration_ms": 5}))
else:
    print(json.dumps({"status": "SUCCESS", "response": "## Verdict: APPROVE", "conversation_id": "g1"}))
'''


def main() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "bin").mkdir()
        for name in ("claude", "agy"):
            (t / "bin" / name).write_text(FAKE)
            (t / "bin" / name).chmod(0o755)
        (t / "cfg").mkdir()
        (t / "cfg/agents").symlink_to(REPO / "agy/agents")
        (t / "cfg/skills").symlink_to(REPO / "agy/skills")
        (t / "req.md").write_text("review this")
        log, out = t / "log.json", t / "out.json"
        base = {
            "PATH": f"{t / 'bin'}:{os.environ['PATH']}", "HOME": tmp, "AGY_CONFIG_DIR": str(t / "cfg"), "FAKE_LOG": str(log),
            "GOOGLE_GENAI_USE_VERTEXAI": "true", "GOOGLE_CLOUD_PROJECT": "p",
        }

        def run(*args, **env):
            log.unlink(missing_ok=True)
            out.unlink(missing_ok=True)
            proc = subprocess.run([str(RUNNER), *args], env={**base, **env}, capture_output=True, text=True)
            return proc, json.loads(log.read_text()) if log.exists() else None

        def review(model, *conv, agent="team-reviewer", **env):
            return run(model, agent, str(t / "req.md"), str(out), *conv, **env)

        # Claude: pinned model and effort, read-only, subscription only, account folder kept
        proc, call = review(
            "claude-opus-5-6-xhigh", ANTHROPIC_API_KEY="k", CLAUDE_CODE_USE_VERTEX="1", ANTHROPIC_BASE_URL="u",
            ORCA_PANE_KEY="k", CLAUDECODE="1", CLAUDE_CODE_EFFORT_LEVEL="low", CLAUDE_CONFIG_DIR="/cfg",
        )
        assert proc.returncode == 0 and "conversation_id: c1" in proc.stdout, proc
        args = call["args"]
        opt = lambda name: args[args.index(name) + 1]
        assert (opt("--model"), opt("--effort")) == ("claude-opus-5-6", "xhigh")
        assert opt("--tools") == "Read,Grep,Glob,WebSearch" and "--safe-mode" in args and "--resume" not in args
        assert "You are the reviewer" in opt("--append-system-prompt") and "mainAgent" not in opt("--append-system-prompt")
        assert call["stdin"] == "review this" and call["env"]["CLAUDE_CONFIG_DIR"] == "/cfg"
        leaked = {"ANTHROPIC_API_KEY", "CLAUDE_CODE_USE_VERTEX", "ANTHROPIC_BASE_URL", "ORCA_PANE_KEY", "CLAUDECODE", "CLAUDE_CODE_EFFORT_LEVEL"} & set(call["env"])
        assert not leaked, leaked
        assert json.loads(out.read_text())["status"] == "SUCCESS"

        _, call = review("claude-opus-5-6-high", "c1")
        args = call["args"]
        assert args[-2:] == ["--resume", "c1"] and opt("--effort") == "high"
        assert opt("--allowedTools") == opt("--tools") and opt("--permission-mode") == "dontAsk" and "--strict-mcp-config" in args

        # A review that quotes the lost-conversation message is still an answer
        assert review("claude-opus-5-6-high", "c1", FAKE_RESULT="No conversation found")[0].returncode == 0

        # The account selected in Orca now wins over the one this terminal started with, not over the user's own
        (t / "selected").write_text("/new")
        orca = {"ORCA_CLAUDE_PROFILE_POINTER": str(t / "selected"), "ORCA_CLAUDE_INJECTED_CONFIG_DIR": "/old"}
        for current, expected in (("/old", "/new"), ("/mine", "/mine")):
            _, call = review("claude-opus-5-6-high", CLAUDE_CONFIG_DIR=current, **orca)
            assert call["env"]["CLAUDE_CONFIG_DIR"] == expected, call["env"]["CLAUDE_CONFIG_DIR"]
        (t / "selected").write_text("")
        _, call = review("claude-opus-5-6-high", CLAUDE_CONFIG_DIR="/old", **orca)
        assert "CLAUDE_CONFIG_DIR" not in call["env"]
        _, call = review("claude-opus-5-6-high", CLAUDE_CONFIG_DIR="/old", ORCA_CLAUDE_USER_CONFIG_DIR="/user", **orca)
        assert call["env"]["CLAUDE_CONFIG_DIR"] == "/user"

        # A passing error is not a reason to spend Vertex credits
        assert review("claude-opus-5-6-high", FAKE_MODE="overloaded")[0].returncode == 1
        assert review("claude-opus-5-6-high", FAKE_MODE="overloaded", FAKE_ERROR="Context limit reached")[0].returncode == 1
        for text in ("Claude usage limit reached", "5-hour limit reached", "You've hit your weekly limit", "Please run /login"):
            assert review("claude-opus-5-6-high", FAKE_MODE="overloaded", FAKE_ERROR=text)[0].returncode == 75, text
        token = json.dumps({"loggedIn": True, "authMethod": "oauth_token", "apiProvider": "firstParty"})
        assert review("claude-opus-5-6-high", FAKE_AUTH=token)[0].returncode == 0

        # Claude can't answer -> 75, the reason in the output; a lost conversation -> 3
        assert review("claude-opus-5-6-high", FAKE_AUTH_FAIL_ONCE=f"{tmp}/hiccup")[0].returncode == 0
        for mode in ("plain", "status429"):
            assert review("claude-opus-5-6-high", FAKE_MODE=mode)[0].returncode == 75, mode
        for mode in ("limit", "limit0"):
            proc, _ = review("claude-opus-5-6-high", FAKE_MODE=mode)
            assert proc.returncode == 75 and "hit your limit" in proc.stderr, proc
        assert json.loads(out.read_text())["status"] == "CLAUDE_UNAVAILABLE"
        assert review("claude-opus-5-6-high", FAKE_MODE="slow", TEAM_AGENT_TIMEOUT_SEC="1")[0].returncode == 75
        for mode in ("nosession", "nosession0"):
            assert review("claude-opus-5-6-high", "x", FAKE_MODE=mode)[0].returncode == 3, mode
        api = json.dumps({"loggedIn": True, "authMethod": "api_key", "apiProvider": "firstParty"})
        vertex = json.dumps({"loggedIn": True, "authMethod": "claude.ai", "apiProvider": "vertex"})
        for auth in ('{"loggedIn": false}', api, vertex, "garbage", "null", "[]"):
            proc, call = review("claude-opus-5-6-high", FAKE_AUTH=auth)
            assert proc.returncode == 75 and call is None, proc

        # Gemini still works, and still refuses to run off Vertex
        proc, call = review("gemini-4-neon-high")
        assert proc.returncode == 0 and call["name"] == "agy" and "reviewer: gemini-4-neon-high" in proc.stdout, proc
        assert review("gemini-4-neon-high", GEMINI_API_KEY="k")[0].returncode == 2

        # Blocked calls
        assert review("claude-opus-5-6-high", agent="team-survey")[0].returncode == 2
        for model in ("claude-sonnet-5-6", "gemini-4-carbon-high"):
            assert review(model)[0].returncode == 2

        # Preflight reports Claude without failing on it
        assert "CLAUDE_OK" in run("--preflight")[0].stdout
        proc, _ = run("--preflight", FAKE_AUTH='{"loggedIn": false}')
        assert proc.returncode == 0 and "VERTEX_OK" in proc.stdout and "CLAUDE_UNAVAILABLE not logged in" in proc.stdout, proc
        for name in ("ANTHROPIC_API_KEY", "CLAUDE_CODE_USE_VERTEX"):
            proc, _ = run("--preflight", **{name: "1"})
            assert proc.returncode == 2 and name in proc.stderr, proc
        assert run("--preflight", CLAUDE_CODE_USE_VERTEX="0")[0].returncode == 0
    print("ok")


if __name__ == "__main__":
    main()

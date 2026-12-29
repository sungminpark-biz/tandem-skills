#!/bin/sh
"true" '''\'
exec python3 "$0" "$@"
'''
"""Headless runner for /team and /debate read-only agents: reviews on the Claude subscription, Gemini on Vertex.

Usage:
  run-agent.sh --preflight
  run-agent.sh <model> <agent> <prompt_file> <out_json_file> [conversation_id]

Exit codes: 1 any other failure (retry once), 2 bad call or billing setup, 3 Claude can't resume that
conversation (start a fresh one), 75 Claude login, usage limit or timeout (use the Gemini fallback model).
"""
import json
import os
import pathlib
import re
import subprocess
import sys

ALLOWED_MODELS = {
    "gemini-4-neon-medium",
    "gemini-4-neon-high",
    "gemini-4-neon-xhigh",
    "gemini-4-hydrogen-medium",
    "gemini-4-hydrogen-high",
    "gemini-4-hydrogen-xhigh",
}
# name -> (claude --model, --effort)
CLAUDE_REVIEWERS = {
    "claude-opus-5-6-high": ("claude-opus-5-6", "high"),
    "claude-opus-5-6-xhigh": ("claude-opus-5-6", "xhigh"),
}
CLAUDE_UNAVAILABLE = 75
CLAUDE_NO_SESSION = 3
CLAUDE_LIMIT_OR_LOGIN = re.compile(r"\b(your|usage|session|hour|weekly|opus|spend|rate)[ _-]limit|out of extra usage|log ?in\b|logged out|authenticat|oauth|credit balance", re.I)
CLAUDE_TOOLS = "Read,Grep,Glob,WebSearch"
CLAUDE_NOTE = """

You run in Claude Code here: `read_file` is Read and `search_web` is WebSearch, and you also have Grep
and Glob, so look up callers yourself. The repo's rules are not loaded for you: read the CLAUDE.md,
GEMINI.md and AGENTS.md files that cover the files under review."""
ALLOWED_AGENTS = {"team-reviewer", "team-survey"}
MAX_PROMPT_BYTES = 200_000


def fail(msg: str, code: int = 2) -> None:
    sys.stderr.write(f"run-agent error: {msg}\n")
    sys.exit(code)


def check_vertex_billing() -> tuple[str, str]:
    if os.environ.get("GOOGLE_GENAI_USE_VERTEXAI", "").lower() != "true":
        fail("GOOGLE_GENAI_USE_VERTEXAI is not 'true'; refusing non-Vertex execution")
    project = os.environ.get("GOOGLE_CLOUD_PROJECT", "").strip()
    if not project:
        fail("GOOGLE_CLOUD_PROJECT is unset; refusing execution without Vertex billing project")
    for key_var in ("GEMINI_API_KEY", "GOOGLE_API_KEY"):
        if os.environ.get(key_var):
            fail(f"{key_var} is set in environment; refusing execution to prevent non-Vertex API key billing")

    settings_file = pathlib.Path.home() / ".gemini" / "antigravity-cli" / "settings.json"
    active_ui_model = ""
    if settings_file.is_file():
        try:
            cfg = json.loads(settings_file.read_text(encoding="utf-8"))
        except Exception as exc:
            fail(f"could not parse {settings_file}: {exc}")
        provider = str(cfg.get("modelProvider") or "").strip().lower()
        if provider not in ("", "vertex", "vertex-ai"):
            fail(f"settings.json has non-Vertex modelProvider='{provider}'; refusing execution")
        active_ui_model = str(cfg.get("model") or "").strip()
        norm = re.sub(r"\s+", " ", active_ui_model.lower())
        is_allowed_ui = (
            "carbon" not in norm
            and (
                norm in ALLOWED_MODELS
                or norm in ("gemini-4-neon", "gemini-4-hydrogen")
                or bool(re.fullmatch(r"gemini 4 (neon|hydrogen)(?: \((?:medium|high|xhigh|extra high)\))?", norm))
            )
        )
        if active_ui_model and not is_allowed_ui:
            fail(
                f"settings.json default model '{active_ui_model}' is not an allowed Gemini 4 Neon/Hydrogen model; "
                "switch /model to Gemini 4 Neon or Hydrogen (Carbon is disabled)"
            )
    return project, active_ui_model


def claude_env() -> dict:
    """Env for `claude`: no API key, gateway or cloud provider (each would bill something other than the
    subscription), no effort override, and nothing tying it to the parent Claude session or Orca pane."""
    drop = re.compile(
        r"ANTHROPIC_|CLAUDE_CODE_USE_|CLAUDE_CODE_(SESSION|CHILD|MESSAGING|EFFORT)|CLAUDECODE$|CLAUDE_EFFORT$"
        r"|ORCA_(PANE_KEY|TAB_ID|AGENT_)"
    )
    env = {k: v for k, v in os.environ.items() if not drop.match(k)}
    # Like Orca's own `claude` shell function: the account selected in Orca now, not the one selected when
    # this terminal opened, unless the user set another CLAUDE_CONFIG_DIR.
    pointer, current = env.get("ORCA_CLAUDE_PROFILE_POINTER"), env.get("CLAUDE_CONFIG_DIR")
    if pointer and current in (None, "", env.get("ORCA_CLAUDE_INJECTED_CONFIG_DIR"), env.get("ORCA_CLAUDE_USER_CONFIG_DIR")):
        try:
            selected = pathlib.Path(pointer).expanduser().read_text(encoding="utf-8").strip()
        except OSError:
            selected = ""
        env.pop("CLAUDE_CONFIG_DIR", None)
        if selected:
            env["CLAUDE_CONFIG_DIR"] = selected
            env.pop("CLAUDE_CODE_OAUTH_TOKEN", None)
        elif env.get("ORCA_CLAUDE_USER_CONFIG_DIR"):
            env["CLAUDE_CONFIG_DIR"] = env["ORCA_CLAUDE_USER_CONFIG_DIR"]
    return env


def claude_problem() -> str:
    """Why Claude can't be used on the subscription, or "" when it can (a used-up limit shows only on a run)."""
    auth = None
    for _ in range(2):  # one hiccup must not send a whole run to Vertex
        try:
            proc = subprocess.run(["claude", "auth", "status"], env=claude_env(), capture_output=True, text=True, timeout=30)
            auth = json.loads(proc.stdout)
        except FileNotFoundError:
            return "'claude' executable not found on PATH"
        except (subprocess.TimeoutExpired, ValueError):
            continue
        if isinstance(auth, dict):
            break
    if not isinstance(auth, dict):
        return "`claude auth status` gave no answer"
    if not auth.get("loggedIn"):
        return "not logged in (run `claude auth login`)"
    if auth.get("authMethod") not in ("claude.ai", "oauth_token") or auth.get("apiProvider") != "firstParty":
        return f"not on a Claude subscription (authMethod={auth.get('authMethod')}, apiProvider={auth.get('apiProvider')})"
    return ""


def run_claude(model: str, prompt_text: str, out_file: pathlib.Path, conv_id: str, agent_file: pathlib.Path) -> None:
    def unavailable(why: str, detail: dict) -> None:
        out_file.write_text(json.dumps({"status": "CLAUDE_UNAVAILABLE", "reason": why, **detail}, ensure_ascii=False, indent=2), encoding="utf-8")
        fail(f"CLAUDE_UNAVAILABLE: {why}", code=CLAUDE_UNAVAILABLE)

    if not agent_file.is_file():
        fail(f"missing required /team asset: {agent_file}")
    problem = claude_problem()
    if problem:
        unavailable(problem, {})

    instructions = re.sub(r"\A---\n.*?\n---\n", "", agent_file.read_text(encoding="utf-8"), flags=re.S) + CLAUDE_NOTE
    model_id, effort = CLAUDE_REVIEWERS[model]
    # --safe-mode: no hooks, plugins, MCP servers or CLAUDE.md. --tools: nothing that writes or runs commands.
    cmd = [
        "claude", "-p", "--safe-mode", "--strict-mcp-config", "--model", model_id, "--effort", effort,
        "--tools", CLAUDE_TOOLS, "--allowedTools", CLAUDE_TOOLS, "--permission-mode", "dontAsk",
        "--append-system-prompt", instructions, "--output-format", "json",
    ]
    if conv_id:
        cmd.extend(["--resume", conv_id])
    timeout_sec = int(os.environ.get("TEAM_AGENT_TIMEOUT_SEC", "1800"))
    try:
        proc = subprocess.run(cmd, env=claude_env(), input=prompt_text, capture_output=True, text=True, timeout=timeout_sec)
    except subprocess.TimeoutExpired:
        unavailable(f"timed out after {timeout_sec}s", {})
    raw = {"returncode": proc.returncode, "stdout": proc.stdout, "stderr": proc.stderr}
    try:
        data = json.loads(proc.stdout)
    except ValueError:
        data = {}
    if not isinstance(data, dict):
        data = {}
    response = str(data.get("result") or "")
    if proc.returncode != 0 or data.get("is_error") or not response.strip():
        if conv_id and "No conversation found" in proc.stdout + proc.stderr:
            out_file.write_text(json.dumps({"status": "NO_SESSION", **raw}, ensure_ascii=False, indent=2), encoding="utf-8")
            fail(f"Claude has no conversation {conv_id} for this folder: run it fresh", code=CLAUDE_NO_SESSION)
        why = (response or str(data.get("errors") or "") or proc.stderr.strip() or ("" if data else proc.stdout) or "no answer").strip()[:300]
        if CLAUDE_LIMIT_OR_LOGIN.search(why) or data.get("api_error_status") in (401, 403, 429):
            unavailable(why, raw)
        out_file.write_text(json.dumps({"status": "ERROR", **raw}, ensure_ascii=False, indent=2), encoding="utf-8")
        fail(f"claude failed: {why}", code=1)

    session_id = data.get("session_id", "")
    out_file.write_text(
        json.dumps({"conversation_id": session_id, "status": "SUCCESS", "model": model, "response": response,
                    "duration_seconds": (data.get("duration_ms") or 0) / 1000, "usage": data.get("usage"),
                    "modelUsage": data.get("modelUsage")}, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    print(f"conversation_id: {session_id}\nstatus: SUCCESS\nreviewer: {model} (Claude subscription)\n---\n{response}")


def parse_agy_json(stdout: str) -> dict:
    stripped = stdout.strip()
    if not stripped:
        raise ValueError("empty stdout from agy")
    try:
        obj = json.loads(stripped)
        if isinstance(obj, dict):
            return obj
    except Exception:
        pass
    for line in reversed(stripped.splitlines()):
        line = line.strip()
        if line.startswith("{") and line.endswith("}"):
            try:
                obj = json.loads(line)
                if isinstance(obj, dict):
                    return obj
            except Exception:
                continue
    raise ValueError("no valid JSON object found in agy stdout")


def main() -> None:
    config_root = pathlib.Path(os.environ.get("AGY_CONFIG_DIR") or (pathlib.Path.home() / ".gemini" / "config"))

    if len(sys.argv) == 2 and sys.argv[1] == "--preflight":
        project, active_ui_model = check_vertex_billing()
        # Reviews drop these variables, but an Orca worker inherits them from the user's shell.
        paid = [k for k in os.environ if re.match(r"(ANTHROPIC_(API_KEY|AUTH_TOKEN|BASE_URL)|CLAUDE_CODE_USE_(VERTEX|BEDROCK|FOUNDRY|MANTLE))$", k)
                and os.environ[k].lower() not in ("", "0", "false")]
        if paid:
            fail(f"{', '.join(sorted(paid))} set in environment: Claude workers would not bill the subscription; unset and restart agy")
        for rel in ("skills/ponytail-review/SKILL.md", "agents/team-reviewer.md", "agents/team-survey.md"):
            if not (config_root / rel).is_file():
                fail(f"missing required /team asset: {config_root / rel}")
        tier = "default"
        cfg_file = config_root / "config.json"
        if cfg_file.is_file():
            try:
                tier = json.loads(cfg_file.read_text(encoding="utf-8")).get("userSettings", {}).get("vertexServiceTier", "default")
            except Exception:
                pass
        print(f"VERTEX_OK project={project} tier={tier} default_ui_model={active_ui_model or 'default'}")
        problem = claude_problem()
        print(f"CLAUDE_UNAVAILABLE {problem}" if problem else "CLAUDE_OK subscription")
        return

    if len(sys.argv) not in (5, 6):
        fail("usage: run-agent.sh [--preflight | <model> <agent> <prompt_file> <out_json_file> [conversation_id]]")

    model, agent, prompt_path, out_path = sys.argv[1:5]
    conv_id = sys.argv[5].strip() if len(sys.argv) == 6 else ""

    if model not in ALLOWED_MODELS and model not in CLAUDE_REVIEWERS:
        fail(f"blocked model '{model}': allowed models are {sorted(CLAUDE_REVIEWERS)} and {sorted(ALLOWED_MODELS)}")
    if agent not in ALLOWED_AGENTS:
        fail(f"blocked agent '{agent}': allowed read-only agents are {sorted(ALLOWED_AGENTS)}")
    if model in CLAUDE_REVIEWERS and agent != "team-reviewer":
        fail(f"{model} runs only team-reviewer")
    if model in ALLOWED_MODELS:
        check_vertex_billing()

    prompt_file = pathlib.Path(prompt_path)
    if not prompt_file.is_file():
        fail(f"prompt file not found: {prompt_path}")
    raw_bytes = prompt_file.read_bytes()
    if not raw_bytes.strip():
        fail(f"prompt file is empty: {prompt_path}")
    if len(raw_bytes) > MAX_PROMPT_BYTES:
        fail(
            f"prompt file exceeds {MAX_PROMPT_BYTES} bytes ({len(raw_bytes)}B): "
            "write diffs/listings to /tmp/team/<slug>/ files and pass their paths instead of inlining"
        )
    prompt_text = raw_bytes.decode("utf-8")
    out_file = pathlib.Path(out_path)
    out_file.parent.mkdir(parents=True, exist_ok=True)

    if model in CLAUDE_REVIEWERS:
        run_claude(model, prompt_text, out_file, conv_id, config_root / "agents" / "team-reviewer.md")
        return

    env = os.environ.copy()
    for key in (
        "ORCA_PANE_KEY",
        "ORCA_TAB_ID",
        "ORCA_AGENT_LAUNCH_TOKEN",
        "ORCA_AGENT_HOOK_ENDPOINT",
        "ORCA_AGENT_HOOK_PORT",
        "ORCA_AGENT_HOOK_TOKEN",
    ):
        env.pop(key, None)

    cmd = [
        "agy",
        "--dangerously-skip-permissions",
        "--model",
        model,
        "--agent",
        agent,
        "--output-format",
        "json",
    ]
    if conv_id:
        cmd.extend(["--conversation", conv_id])
    cmd.append(f"-p={prompt_text}")

    timeout_sec = int(os.environ.get("TEAM_AGENT_TIMEOUT_SEC", "600"))

    try:
        proc = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=timeout_sec)
    except FileNotFoundError:
        fail("'agy' executable not found on PATH", code=127)
    except subprocess.TimeoutExpired as exc:
        t_out = exc.stdout.decode("utf-8", errors="replace") if isinstance(exc.stdout, bytes) else (exc.stdout or "")
        t_err = exc.stderr.decode("utf-8", errors="replace") if isinstance(exc.stderr, bytes) else (exc.stderr or "")
        out_file.write_text(
            json.dumps({"status": "TIMEOUT", "timeout_sec": timeout_sec, "stdout": t_out, "stderr": t_err}, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        fail(f"agy timed out after {timeout_sec}s", code=124)

    if proc.returncode != 0:
        out_file.write_text(
            json.dumps({"status": "ERROR", "returncode": proc.returncode, "stdout": proc.stdout, "stderr": proc.stderr}, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        sys.stderr.write(proc.stderr or proc.stdout)
        sys.exit(proc.returncode)

    try:
        data = parse_agy_json(proc.stdout)
    except ValueError as exc:
        out_file.write_text(
            json.dumps({"status": "PARSE_ERROR", "error": str(exc), "stdout": proc.stdout, "stderr": proc.stderr}, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        fail(f"invalid JSON output from agy: {exc}", code=1)

    status = str(data.get("status", ""))
    response = str(data.get("response") or "")
    if status != "SUCCESS" or not response.strip():
        out_file.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        fail(f"agent returned status='{status}' with empty or failed response", code=1)

    out_file.write_text(json.dumps(data, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"conversation_id: {data.get('conversation_id', '')}")
    print(f"status: {status}")
    print(f"reviewer: {model} (Vertex credits)" if agent == "team-reviewer" else f"model: {model}")
    print("---")
    print(response)


if __name__ == "__main__":
    main()

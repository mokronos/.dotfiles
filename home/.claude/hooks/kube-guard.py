#!/usr/bin/env python3
"""Claude Code PreToolUse hook that applies a per-cluster policy to Kubernetes commands.

Every Kubernetes command must name its cluster with --context (helm: --kube-context) or --kubeconfig.
The cluster list is KUBECONFIG as a non-interactive zsh sees it (~/.zshenv).

Policy: ~/.claude/kube-guard.local, one rule per line: `<mode> <regex>`. The case-insensitive regex
matches the context name, cluster name, user or API server of the target. The first matching rule wins.
  full       allow everything
  read-only  allow reads, ask before anything else
  deny       block everything
Clusters without a matching rule are read-only. Secrets and raw kubeconfig credentials are always blocked.
"""

import json
import os
import re
import shlex
import subprocess
import sys
from pathlib import Path

POLICY_FILE = Path.home() / ".claude" / "kube-guard.local"
MODES = ("full", "read-only", "deny")
TOOLS = {"kubectl", "helm", "k9s", "stern", "flux", "kubectx", "kubens"}
TOOL_PATTERN = re.compile(r"(?<![\w-])(" + "|".join(TOOLS) + r")(?![\w-])")
SEGMENT_SPLIT = re.compile(r"&&|\|\||\$\(|[;|\n`()]")
WRAPPERS = {"sudo", "env", "command", "exec", "time", "nice", "watch", "xargs"}
SHELLS = {"sh", "bash", "zsh"}
VALUE_FLAGS = {
    "-n", "--namespace", "--context", "--kube-context", "--kubeconfig", "--cluster", "--user", "-s", "--server",
    "--as", "--as-group", "--request-timeout", "-l", "--selector", "-o", "--output", "-c", "--container",
    "-f", "--filename", "--since", "--since-time", "--tail", "--field-selector", "--sort-by", "--revision",
}
READS = {
    "kubectl": {
        "get", "describe", "logs", "top", "events", "explain", "api-resources", "api-versions", "version",
        "cluster-info", "diff", "wait", "auth can-i", "auth whoami", "rollout status", "rollout history",
    },
    "helm": {"list", "ls", "status", "get", "history", "show", "template", "search", "version", "lint"},
    "flux": {"get", "logs", "check", "tree", "stats", "version", "events", "trace"},
}
LOCAL_READS = {"config get-contexts", "config get-clusters", "config get-users", "config current-context", "config view"}
SEVERITY = {"allow": 0, "ask": 1, "deny": 2}


class Decision(Exception):
    def __init__(self, decision: str, reason: str):
        self.decision, self.reason = decision, reason


def respond(decision: str, reason: str) -> None:
    output = {"hookEventName": "PreToolUse", "permissionDecision": decision, "permissionDecisionReason": f"kube-guard: {reason}"}
    json.dump({"hookSpecificOutput": output}, sys.stdout)


def load_policy() -> list[tuple[str, re.Pattern[str]]]:
    if not POLICY_FILE.exists():
        return []
    rules = []
    for line in POLICY_FILE.read_text().splitlines():
        mode, _, pattern = line.strip().partition(" ")
        if not mode or mode.startswith("#"):
            continue
        if mode not in MODES or not pattern.strip():
            raise Decision("deny", f"invalid rule '{line.strip()}' in {POLICY_FILE}")
        rules.append((mode, re.compile(pattern.strip(), re.IGNORECASE)))
    return rules


def shell_kubeconfig() -> str:
    return subprocess.run(["zsh", "-c", 'print -rn -- "$KUBECONFIG"'], capture_output=True, text=True, timeout=5).stdout


def kubeconfig_view(kubeconfig: str) -> dict:
    result = subprocess.run(
        ["kubectl", "config", "view", "-o", "json"],
        env={**os.environ, "KUBECONFIG": kubeconfig},
        capture_output=True,
        text=True,
        timeout=10,
    )
    if result.returncode != 0:
        raise Decision("deny", f"could not read kubeconfig: {result.stderr.strip()}")
    return json.loads(result.stdout)


def identity(config: dict, context_name: str) -> list[str] | None:
    context = next((c for c in config.get("contexts") or [] if c["name"] == context_name), None)
    if context is None:
        return None
    cluster_name = context["context"].get("cluster", "")
    cluster = next((c for c in config.get("clusters") or [] if c["name"] == cluster_name), {})
    return [context_name, cluster_name, context["context"].get("user", ""), cluster.get("cluster", {}).get("server", "")]


def tokenize(segment: str) -> list[str]:
    try:
        return shlex.split(segment)
    except ValueError:
        return segment.split()


def command_word(tokens: list[str]) -> tuple[int, dict[str, str]]:
    env, i = {}, 0
    while i < len(tokens):
        token = tokens[i]
        if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*=.*", token):
            key, value = token.split("=", 1)
            env[key] = value
        elif token == "mise" and "--" in tokens[i:]:
            i = tokens.index("--", i)
        elif Path(token).name not in WRAPPERS and not token.startswith("-"):
            return i, env
        i += 1
    return len(tokens), env


def flag_value(args: list[str], name: str) -> str | None:
    for i, arg in enumerate(args):
        if arg == name and i + 1 < len(args):
            return args[i + 1]
        if arg.startswith(name + "="):
            return arg.split("=", 1)[1]
    return None


def positionals(args: list[str]) -> list[str]:
    result, skip = [], False
    for arg in args:
        if skip:
            skip = False
        elif arg.startswith("-"):
            skip = arg in VALUE_FLAGS
        else:
            result.append(arg)
    return result


def verb(args: list[str]) -> str | None:
    words = positionals(args)
    if not words:
        return None
    return " ".join(words[:2]) if words[0] in ("auth", "rollout", "config") else words[0]


def is_read(tool: str, args: list[str]) -> bool:
    return tool == "stern" or verb(args) in READS.get(tool, set())


def evaluate(segment: str, rules: list[tuple[str, re.Pattern[str]]], default_kubeconfig: str) -> list[tuple[str, str]]:
    tokens = tokenize(segment)
    index, env = command_word(tokens)
    if index >= len(tokens):
        return []
    name, args = Path(tokens[index]).name, tokens[index + 1 :]
    if name in SHELLS and "-c" in args and args.index("-c") + 1 < len(args):
        return evaluate_command(args[args.index("-c") + 1], rules, default_kubeconfig)
    if name not in TOOLS:
        return []
    tool = name

    if tool in ("kubectx", "kubens"):
        return [("ask", f"{tool} changes the default context of every shell; name the cluster with --context instead")]
    if tool == "kubectl" and re.search(r"\bsecrets?\b", segment):
        return [("deny", "reading or changing Secrets is not allowed")]
    if re.search(r"--(raw|flatten)\b", segment):
        return [("deny", "printing raw kubeconfig credentials is not allowed")]
    if tool == "kubectl" and (verb(args) in LOCAL_READS or args == ["version", "--client"]):
        return [("allow", "local kubeconfig read")]
    if tool == "kubectl" and verb(args) and verb(args).startswith("config"):
        return [("ask", "changes the local kubeconfig")]

    context_flag = "--kube-context" if tool == "helm" else "--context"
    context = flag_value(args, context_flag)
    kubeconfig = flag_value(args, "--kubeconfig") or env.get("KUBECONFIG")
    if kubeconfig is not None:
        kubeconfig = ":".join(os.path.expandvars(os.path.expanduser(p)) for p in kubeconfig.split(":"))
    if context is None and kubeconfig is None:
        return [("deny", f"name the cluster with {context_flag} <name>")]

    config = kubeconfig_view(kubeconfig or default_kubeconfig)
    target = context or config.get("current-context", "")
    values = identity(config, target)
    if values is None:
        known = ", ".join(c["name"] for c in config.get("contexts") or [])
        return [("deny", f"unknown context '{target}'; known: {known}")]

    mode = next((m for m, p in rules if any(p.search(v) for v in values)), "read-only")
    if mode == "deny":
        return [("deny", f"'{target}' is blocked")]
    if mode == "full" or is_read(tool, args):
        return [("allow", f"'{target}' ({mode})")]
    return [("ask", f"'{target}' is read-only for Claude; this command changes it")]


def evaluate_command(command: str, rules: list[tuple[str, re.Pattern[str]]], default_kubeconfig: str) -> list[tuple[str, str]]:
    return [r for s in SEGMENT_SPLIT.split(command) if TOOL_PATTERN.search(s) for r in evaluate(s, rules, default_kubeconfig)]


def main() -> None:
    event = json.load(sys.stdin)
    command = event.get("tool_input", {}).get("command", "")
    if not TOOL_PATTERN.search(command):
        return
    try:
        results = evaluate_command(command, load_policy(), shell_kubeconfig())
    except Decision as d:
        respond(d.decision, d.reason)
        return
    if not results:
        return
    decision, reason = max(results, key=lambda r: SEVERITY[r[0]])
    if decision == "ask" and event.get("permission_mode") == "bypassPermissions":
        decision, reason = "deny", f"{reason}; nobody is asked in bypassPermissions mode, so the user has to run it"
    respond(decision, reason)


if __name__ == "__main__":
    main()

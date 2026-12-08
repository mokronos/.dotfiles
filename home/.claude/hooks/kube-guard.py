#!/usr/bin/env python3
"""Claude Code PreToolUse hook that blocks Kubernetes commands targeting protected clusters.

Protected clusters are listed in ~/.claude/kube-guard.local, one case-insensitive regex per line.
A pattern matches against the command text and against the name, cluster, user and server
of every context the command would use.
"""

import json
import os
import re
import shlex
import subprocess
import sys
from pathlib import Path

PATTERNS_FILE = Path.home() / ".claude" / "kube-guard.local"
KUBE_TOOL = re.compile(r"(?<![\w-])(kubectl|kubectx|kubens|helm|k9s|stern|flux)(?![\w-])")
CONTEXT_FLAG = re.compile(r"--(?:kube-)?context(?:=|\s+)(\S+)")
KUBECONFIG_FLAG = re.compile(r"(?:--kubeconfig(?:=|\s+)|\bKUBECONFIG=)(\S+)")
LOCAL_CONFIG_READ = re.compile(r"\bkubectl\s+config\s+(get-contexts|get-clusters|get-users|current-context|view)\b")
RAW_CONFIG = re.compile(r"\bkubectl\s+config\s+view\b.*--(raw|flatten)\b")
PREVIOUS_CONTEXT = re.compile(r"\bkubectx\s+-(\s|$|[;&|])")


def deny(reason: str) -> None:
    json.dump(
        {
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "deny",
                "permissionDecisionReason": f"kube-guard: {reason}",
            }
        },
        sys.stdout,
    )
    sys.exit(0)


def load_patterns() -> list[re.Pattern[str]]:
    if not PATTERNS_FILE.exists():
        return []
    lines = (line.strip() for line in PATTERNS_FILE.read_text().splitlines())
    return [re.compile(line, re.IGNORECASE) for line in lines if line and not line.startswith("#")]


def unquote(value: str) -> str:
    return os.path.expanduser(os.path.expandvars(shlex.split(value)[0] if value[0] in "'\"" else value))


def kubeconfig_view(kubeconfig: str | None) -> dict:
    env = dict(os.environ)
    if kubeconfig:
        env["KUBECONFIG"] = kubeconfig
    result = subprocess.run(
        ["kubectl", "config", "view", "-o", "json"], env=env, capture_output=True, text=True, timeout=10
    )
    if result.returncode != 0:
        deny(f"could not read kubeconfig to resolve the target cluster: {result.stderr.strip()}")
    return json.loads(result.stdout)


def context_identity(config: dict, context_name: str) -> list[str]:
    context = next((c for c in config.get("contexts") or [] if c["name"] == context_name), None)
    if context is None:
        return [context_name]
    cluster_name = context["context"].get("cluster", "")
    cluster = next((c for c in config.get("clusters") or [] if c["name"] == cluster_name), {})
    return [
        context_name,
        cluster_name,
        context["context"].get("user", ""),
        cluster.get("cluster", {}).get("server", ""),
    ]


def previous_context() -> str:
    state = Path.home() / ".kube" / "kubectx"
    return state.read_text().strip() if state.exists() else ""


def main() -> None:
    event = json.load(sys.stdin)
    command = event.get("tool_input", {}).get("command", "")
    if not KUBE_TOOL.search(command):
        return

    if RAW_CONFIG.search(command):
        deny("printing raw kubeconfig credentials is not allowed")

    patterns = load_patterns()
    if not patterns:
        return

    def protected(value: str) -> bool:
        return any(p.search(value) for p in patterns)

    if protected(command):
        deny("the command references a protected cluster")

    if PREVIOUS_CONTEXT.search(command) and protected(previous_context()):
        deny("`kubectx -` would switch to a protected cluster")

    kubeconfigs = [unquote(v) for v in KUBECONFIG_FLAG.findall(command)] or [None]
    contexts = [unquote(v) for v in CONTEXT_FLAG.findall(command)]
    only_reads_local_config = not contexts and all(
        LOCAL_CONFIG_READ.search(segment) or not KUBE_TOOL.search(segment)
        for segment in re.split(r"&&|\|\||[;|\n]", command)
    )
    if only_reads_local_config:
        return

    for kubeconfig in kubeconfigs:
        config = kubeconfig_view(kubeconfig)
        targets = contexts or [config.get("current-context", "")]
        for target in targets:
            if any(protected(value) for value in context_identity(config, target)):
                deny(f"context '{target}' points to a protected cluster")


if __name__ == "__main__":
    main()

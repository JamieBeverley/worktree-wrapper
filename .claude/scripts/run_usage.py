#!/usr/bin/env python3
"""Report input tokens per worker tree for a Claude Code session.

Usage: run_usage.py [session-id]
- Run from the directory the session started in.
- Defaults to that directory's most recently active session.

Columns:
- total input: context sent, summed over every API call. This is the cost metric.
- final context: size of the top-level agent's last request.
"""

import json
import re
import sys
from pathlib import Path


def _load_usage(path: Path) -> list[dict]:
    usage_by_message = {}
    with path.open() as transcript:
        for line in transcript:
            try:
                record = json.loads(line)
            except json.JSONDecodeError:
                continue
            message = record.get("message") or {}
            if record.get("type") == "assistant" and message.get("usage"):
                usage_by_message[message.get("id")] = message["usage"]
    return list(usage_by_message.values())


def _context_size(usage: dict) -> int:
    return (
        usage.get("input_tokens", 0)
        + usage.get("cache_read_input_tokens", 0)
        + usage.get("cache_creation_input_tokens", 0)
    )


def _load_subagents(session_dir: Path) -> dict[str, dict]:
    agents = {}
    for path in sorted((session_dir / "subagents").glob("agent-*.jsonl")):
        meta_path = path.with_suffix(".meta.json")
        meta = json.loads(meta_path.read_text()) if meta_path.exists() else {}
        agents[path.stem.removeprefix("agent-")] = {
            "usage": _load_usage(path),
            "parent": meta.get("parentAgentId"),
            "description": meta.get("description", "(no description)"),
        }
    return agents


def _root_of(agent_id: str, agents: dict[str, dict]) -> str:
    while (parent := agents[agent_id]["parent"]) in agents:
        agent_id = parent
    return agent_id


def _print_row(name: str, agent_count: int, usages: list[dict], final: list[dict]) -> None:
    total = sum(_context_size(usage) for usage in usages)
    last = _context_size(final[-1]) if final else 0
    print(f"{total:>13,} {last:>13,} {len(usages):>6} {agent_count:>7}  {name}")


def main() -> None:
    project = Path.home() / ".claude/projects" / re.sub(r"[^a-zA-Z0-9]", "-", str(Path.cwd()))
    if len(sys.argv) > 1:
        session = project / f"{sys.argv[1]}.jsonl"
    else:
        session = max(project.glob("*.jsonl"), key=lambda path: path.stat().st_mtime)

    agents = _load_subagents(session.with_suffix(""))
    trees: dict[str, list[str]] = {}
    for agent_id in agents:
        trees.setdefault(_root_of(agent_id, agents), []).append(agent_id)

    print(f"session {session.stem}")
    print(f"{'total input':>13} {'final context':>13} {'calls':>6} {'agents':>7}  name")
    coordinator = _load_usage(session)
    _print_row("(this session, excluding sub-agents)", 1, coordinator, coordinator)
    for root, members in trees.items():
        usages = [usage for member in members for usage in agents[member]["usage"]]
        _print_row(agents[root]["description"], len(members), usages, agents[root]["usage"])


if __name__ == "__main__":
    main()

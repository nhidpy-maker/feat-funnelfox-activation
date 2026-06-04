"""Read/write the raw message log.

Layout:  raw/discord/<channel-name>/<YYYY-MM-DD>.jsonl
One JSON object per line. This is the CAPTURE layer — append-only, never edited
by hand, read only by the digest. It exists for provenance: every SoT change can
be traced back to the exact messages that caused it.
"""
from __future__ import annotations

import json
import re
from dataclasses import asdict, dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Iterable

_SAFE = re.compile(r"[^a-zA-Z0-9_-]+")


def _slug(name: str) -> str:
    return _SAFE.sub("-", name).strip("-").lower() or "unknown"


@dataclass
class RawMessage:
    id: str
    ts: str            # ISO 8601, UTC
    channel: str
    channel_id: int
    author: str
    author_id: int
    content: str
    reply_to: str | None = None

    @classmethod
    def from_dict(cls, d: dict) -> "RawMessage":
        return cls(**{k: d.get(k) for k in cls.__dataclass_fields__})  # type: ignore[arg-type]


def append(raw_dir: Path, msg: RawMessage) -> Path:
    """Append one message to today's file for its channel. Returns the file path."""
    day = msg.ts[:10]  # YYYY-MM-DD
    path = raw_dir / _slug(msg.channel) / f"{day}.jsonl"
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("a", encoding="utf-8") as f:
        f.write(json.dumps(asdict(msg), ensure_ascii=False) + "\n")
    return path


def read_since(raw_dir: Path, since: datetime) -> list[RawMessage]:
    """All messages with ts > `since`, sorted chronologically across every channel."""
    out: list[RawMessage] = []
    if not raw_dir.exists():
        return out
    for jsonl in raw_dir.rglob("*.jsonl"):
        for line in jsonl.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if not line:
                continue
            try:
                m = RawMessage.from_dict(json.loads(line))
            except (json.JSONDecodeError, TypeError):
                continue
            if _parse(m.ts) > since:
                out.append(m)
    out.sort(key=lambda m: m.ts)
    return out


def _parse(ts: str) -> datetime:
    dt = datetime.fromisoformat(ts.replace("Z", "+00:00"))
    return dt if dt.tzinfo else dt.replace(tzinfo=timezone.utc)


def render_for_prompt(messages: Iterable[RawMessage]) -> str:
    """Flatten messages into a readable transcript for the extraction prompt."""
    lines = []
    for m in messages:
        reply = f" (reply to {m.reply_to})" if m.reply_to else ""
        lines.append(f"[{m.ts}] #{m.channel} <{m.author}>{reply} (msg {m.id}): {m.content}")
    return "\n".join(lines)

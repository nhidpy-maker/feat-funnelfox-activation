"""Digest cursor: the timestamp of the last message we already processed.

Lives at tooling/.state/cursor.json (git-ignored — it's machine state, not SoT).
"""
from __future__ import annotations

import json
from datetime import datetime, timedelta, timezone
from pathlib import Path


def _cursor_file(state_dir: Path) -> Path:
    return state_dir / "cursor.json"


def get_cursor(state_dir: Path, lookback_hours: int) -> datetime:
    f = _cursor_file(state_dir)
    if f.exists():
        data = json.loads(f.read_text(encoding="utf-8"))
        return datetime.fromisoformat(data["last_ts"])
    # First run ever: look back N hours so we don't ingest the whole history.
    return datetime.now(timezone.utc) - timedelta(hours=lookback_hours)


def set_cursor(state_dir: Path, ts: datetime) -> None:
    f = _cursor_file(state_dir)
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(json.dumps({"last_ts": ts.isoformat()}), encoding="utf-8")

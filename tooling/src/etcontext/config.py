"""Central config, loaded from the environment / .env file.

Every value here is meant to be swappable — nothing about the *system* depends
on a specific token, repo, or channel. Change .env, not the code.
"""
from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path

from dotenv import load_dotenv

# Load tooling/.env explicitly (two dirs up from this file) so it works no matter
# what the working directory is — important when launchd/systemd runs us in the bg.
_ENV = Path(__file__).resolve().parents[2] / ".env"
load_dotenv(_ENV if _ENV.exists() else None)


def _split_ids(raw: str | None) -> set[int]:
    if not raw:
        return set()
    return {int(x.strip()) for x in raw.split(",") if x.strip()}


@dataclass(frozen=True)
class Config:
    discord_token: str
    channel_ids: set[int]
    webhook_url: str
    pm_discord_id: str
    sot_review_channel_id: str

    repo_dir: Path
    github_repo: str
    base_branch: str

    claude_bin: str
    lookback_hours: int

    @classmethod
    def load(cls) -> "Config":
        repo_dir = Path(os.environ.get("REPO_DIR", ".")).expanduser().resolve()
        return cls(
            discord_token=os.environ.get("DISCORD_BOT_TOKEN", ""),
            channel_ids=_split_ids(os.environ.get("DISCORD_CHANNEL_IDS")),
            webhook_url=os.environ.get("DISCORD_WEBHOOK_URL", ""),
            pm_discord_id=os.environ.get("PM_DISCORD_ID", ""),
            sot_review_channel_id=os.environ.get("SOT_REVIEW_CHANNEL_ID", ""),
            repo_dir=repo_dir,
            github_repo=os.environ.get("GITHUB_REPO", ""),
            base_branch=os.environ.get("BASE_BRANCH", "main"),
            claude_bin=os.environ.get("CLAUDE_BIN", "claude"),
            lookback_hours=int(os.environ.get("DIGEST_LOOKBACK_HOURS", "24")),
        )

    @property
    def raw_dir(self) -> Path:
        return self.repo_dir / "raw" / "discord"

    @property
    def state_dir(self) -> Path:
        return self.repo_dir / "tooling" / ".state"

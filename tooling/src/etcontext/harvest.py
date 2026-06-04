"""Harvest — ONE-TIME backfill of the SoT from an existing codebase or doc folder.

Where the hourly `digest` pulls *new* knowledge from chat, `harvest` pulls *existing*
knowledge from a repo/folder you already have: tech stack, architecture, API, data models,
design tokens, conventions, and per-feature behaviour. Output is a PR the PM curates.

Usage:
    PYTHONPATH=tooling/src python -m etcontext.harvest <source_dir> [label]

  <source_dir>  absolute path to the codebase/folder to read (cloned repo, research dir…)
  [label]       short slug for the branch/PR (default: basename of source_dir)

Unlike the digest, harvest IS allowed to write contracts/ (seeding contracts from real
code is the point). The PM reviews everything in the PR.
"""
from __future__ import annotations

import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

from . import gitutil
from .config import Config
from .digest import _sot_tree  # reuse the SoT-tree renderer
from .notify import ping_pm

# Harvest may touch contracts/ and create CONVENTIONS.md — broader than the digest.
HARVEST_PATHS = ["decisions", "features", "contracts", "glossary.md", "CONVENTIONS.md"]


def _build_prompt(repo_dir: Path, source: Path) -> str:
    template = (repo_dir / "tooling" / "prompts" / "harvest.md").read_text(encoding="utf-8")
    return (template
            .replace("{{SOURCE}}", str(source))
            .replace("{{SOT_TREE}}", _sot_tree(repo_dir)))


def _run_claude(cfg: Config, prompt: str, source: Path) -> str:
    cmd = [
        cfg.claude_bin, "-p", prompt,
        "--permission-mode", "acceptEdits",
        # Read/Glob/Grep span the source repo; Edit/Write target the SoT.
        "--allowedTools", "Read,Edit,Write,Glob,Grep",
        # let Claude read outside the SoT working dir (the source codebase)
        "--add-dir", str(source),
    ]
    print(f"$ claude -p <harvest prompt>  (reading {source})")
    res = subprocess.run(cmd, cwd=str(cfg.repo_dir), capture_output=True, text=True)
    if res.stderr.strip():
        print(res.stderr.rstrip(), file=sys.stderr)
    if res.returncode != 0:
        raise RuntimeError(f"claude exited {res.returncode}")
    return res.stdout.strip()


def run(cfg: Config, source: Path, label: str) -> None:
    if not source.exists():
        raise SystemExit(f"source not found: {source}")
    now = datetime.now(timezone.utc)

    summary = _run_claude(cfg, _build_prompt(cfg.repo_dir, source), source)
    print("\n----- claude summary -----\n" + summary + "\n--------------------------\n")

    if not gitutil.has_changes(cfg.repo_dir, *HARVEST_PATHS):
        print("[harvest] Claude produced no SoT changes.")
        return

    branch = f"harvest/{label}-{now:%Y-%m-%d-%H%M}"
    gitutil.run(["git", "checkout", "-B", branch], cfg.repo_dir)
    gitutil.commit_paths(cfg.repo_dir, f"harvest: backfill SoT from {label}", *HARVEST_PATHS)
    gitutil.push(cfg.repo_dir, branch)

    pr_body = (
        f"One-time **harvest** of existing knowhow from `{label}` ({source}).\n\n"
        f"{summary}\n\n---\n_PM: review section by section — keep what's right, edit/close what's off. "
        f"This seeded `contracts/` from real code; double-check those especially._"
    )
    pr_url = gitutil.open_pr(
        cfg.repo_dir, cfg.github_repo, cfg.base_branch, branch,
        title=f"Harvest — {label} ({now:%Y-%m-%d})",
        body=pr_body, labels=["harvest", "sot"],
    )
    ping_pm(cfg.webhook_url, cfg.pm_discord_id, pr_url,
            f"🌾 Harvest từ `{label}`:\n{summary}")
    gitutil.run(["git", "checkout", cfg.base_branch], cfg.repo_dir, check=False)


def main() -> None:
    if len(sys.argv) < 2:
        raise SystemExit("usage: python -m etcontext.harvest <source_dir> [label]")
    source = Path(sys.argv[1]).expanduser().resolve()
    label = sys.argv[2] if len(sys.argv) > 2 else source.name
    run(Config.load(), source, label)


if __name__ == "__main__":
    main()

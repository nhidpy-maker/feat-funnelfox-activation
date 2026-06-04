"""Harvest — ONE-TIME backfill of the SoT from an existing codebase or doc folder.

Where the hourly `digest` pulls *new* knowledge from chat, `harvest` pulls *existing*
knowledge from a repo/folder you already have: tech stack, architecture, API, data models,
design tokens, conventions, and per-feature behaviour. Output is a PR the PM curates.

Two modes:
  (default)     authoritative — seed decisions/contracts/features from the PRODUCTION app.
  --reference   research — capture knowhow into reference/<label>/ ONLY. Never touches
                contracts/features/decisions. Use for R&D / prototypes / supporting repos.

Usage:
    PYTHONPATH=tooling/src python -m etcontext.harvest <source_dir> [label] [--reference]

  <source_dir>  absolute path to the codebase/folder to read
  [label]       short slug for the branch/PR + reference subfolder (default: basename)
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

# Authoritative harvest may touch contracts/ and create CONVENTIONS.md.
HARVEST_PATHS = ["decisions", "features", "contracts", "glossary.md", "CONVENTIONS.md"]
# Reference harvest is confined to reference/.
REFERENCE_PATHS = ["reference"]


def _build_prompt(repo_dir: Path, source: Path, label: str, reference: bool) -> str:
    name = "harvest-reference.md" if reference else "harvest.md"
    template = (repo_dir / "tooling" / "prompts" / name).read_text(encoding="utf-8")
    return (template
            .replace("{{SOURCE}}", str(source))
            .replace("{{LABEL}}", label)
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


def run(cfg: Config, source: Path, label: str, reference: bool = False) -> None:
    if not source.exists():
        raise SystemExit(f"source not found: {source}")
    now = datetime.now(timezone.utc)
    paths = REFERENCE_PATHS if reference else HARVEST_PATHS
    kind = "reference" if reference else "harvest"

    summary = _run_claude(cfg, _build_prompt(cfg.repo_dir, source, label, reference), source)
    print("\n----- claude summary -----\n" + summary + "\n--------------------------\n")

    if not gitutil.has_changes(cfg.repo_dir, *paths):
        print(f"[{kind}] Claude produced no changes.")
        return

    branch = f"{kind}/{label}-{now:%Y-%m-%d-%H%M}"
    gitutil.run(["git", "checkout", "-B", branch], cfg.repo_dir)
    gitutil.commit_paths(cfg.repo_dir, f"{kind}: {label}", *paths)
    gitutil.push(cfg.repo_dir, branch)

    if reference:
        pr_body = (
            f"**Reference harvest** (knowhow only, non-binding) from `{label}` ({source}).\n\n"
            f"{summary}\n\n---\n_Lives in `reference/{label}/`. Does NOT change contracts/features. "
            f"See CONFLICTS.md for anything that disagrees with production._"
        )
        labels = ["reference", "sot"]
        ping = f"📚 Reference từ `{label}`:\n{summary}"
        title = f"Reference — {label} ({now:%Y-%m-%d})"
    else:
        pr_body = (
            f"One-time **harvest** of existing knowhow from `{label}` ({source}).\n\n"
            f"{summary}\n\n---\n_PM: review section by section. This seeded `contracts/` from real code._"
        )
        labels = ["harvest", "sot"]
        ping = f"🌾 Harvest từ `{label}`:\n{summary}"
        title = f"Harvest — {label} ({now:%Y-%m-%d})"

    pr_url = gitutil.open_pr(cfg.repo_dir, cfg.github_repo, cfg.base_branch, branch,
                            title=title, body=pr_body, labels=labels)
    ping_pm(cfg.webhook_url, cfg.pm_discord_id, pr_url, ping)
    gitutil.run(["git", "checkout", cfg.base_branch], cfg.repo_dir, check=False)


def main() -> None:
    argv = [a for a in sys.argv[1:] if a != "--reference"]
    reference = "--reference" in sys.argv
    if not argv:
        raise SystemExit("usage: python -m etcontext.harvest <source_dir> [label] [--reference]")
    source = Path(argv[0]).expanduser().resolve()
    label = argv[1] if len(argv) > 1 else source.name
    run(Config.load(), source, label, reference)


if __name__ == "__main__":
    main()

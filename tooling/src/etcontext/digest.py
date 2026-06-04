"""Digest orchestrator — turns new chat into a PR the PM approves.

Flow (one run, fired by cron/systemd timer):
  1. Read new raw messages since the saved cursor.
  2. Commit the raw to `main` (provenance — needs no review).
  3. Run `claude -p` headless IN the repo. Claude edits SoT files per prompts/extract.md
     and prints a human summary to stdout.
  4. If Claude changed any SoT file → branch, commit, push, open a PR, ping the PM.
     If not → just advance the cursor.
  5. Advance the cursor to the newest message processed.

Idempotent-ish: the cursor only advances on success, so a crashed run re-processes
the same window next time rather than losing messages.
"""
from __future__ import annotations

import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

from . import gitutil, raw_store, state
from .config import Config
from .notify import ping_pm

# SoT areas the digest is allowed to change. contracts/ is deliberately absent.
SOT_PATHS = ["decisions", "features", "glossary.md"]
RAW_PATH = "raw"


def _branch_name(now: datetime) -> str:
    return f"digest/{now:%Y-%m-%d-%H%M}"


def _build_prompt(repo_dir: Path, transcript: str) -> str:
    template = (repo_dir / "tooling" / "prompts" / "extract.md").read_text(encoding="utf-8")
    tree = _sot_tree(repo_dir)
    return template.replace("{{SOT_TREE}}", tree).replace("{{MESSAGES}}", transcript)


def _sot_tree(repo_dir: Path) -> str:
    lines = []
    for area in ("decisions", "features", "contracts"):
        base = repo_dir / area
        if not base.exists():
            continue
        for p in sorted(base.rglob("*")):
            if p.is_file() and p.suffix in {".md", ".yaml", ".yml", ".sql", ".json"}:
                lines.append(str(p.relative_to(repo_dir)))
    if (repo_dir / "glossary.md").exists():
        lines.append("glossary.md")
    return "\n".join(lines) or "(empty — first run)"


def _run_claude(cfg: Config, prompt: str) -> str:
    """Run Claude Code headless in the repo. It edits files; we capture its summary."""
    cmd = [
        cfg.claude_bin, "-p", prompt,
        "--permission-mode", "acceptEdits",
        "--allowedTools", "Read,Edit,Write,Glob,Grep",
    ]
    print("$ claude -p <prompt>  (editing SoT in place)")
    res = subprocess.run(cmd, cwd=str(cfg.repo_dir), capture_output=True, text=True)
    if res.stderr.strip():
        print(res.stderr.rstrip(), file=sys.stderr)
    if res.returncode != 0:
        raise RuntimeError(f"claude exited {res.returncode}")
    return res.stdout.strip()


def run(cfg: Config) -> None:
    now = datetime.now(timezone.utc)
    cursor = state.get_cursor(cfg.state_dir, cfg.lookback_hours)
    messages = raw_store.read_since(cfg.raw_dir, cursor)
    print(f"[digest] {len(messages)} new message(s) since {cursor.isoformat()}")
    if not messages:
        return

    newest = max(raw_store._parse(m.ts) for m in messages)

    # 2. Persist raw to main for provenance (no review needed for logs).
    if gitutil.has_changes(cfg.repo_dir, RAW_PATH):
        base = cfg.base_branch
        gitutil.run(["git", "checkout", base], cfg.repo_dir, check=False)
        gitutil.commit_paths(cfg.repo_dir, f"chore(raw): ingest chat up to {newest:%Y-%m-%d %H:%M}", RAW_PATH)
        gitutil.run(["git", "push", "origin", base], cfg.repo_dir, check=False)

    # 3. Let Claude edit the SoT.
    transcript = raw_store.render_for_prompt(messages)
    summary = _run_claude(cfg, _build_prompt(cfg.repo_dir, transcript))
    print("\n----- claude summary -----\n" + summary + "\n--------------------------\n")

    if summary.strip() == "NO CHANGES" or not gitutil.has_changes(cfg.repo_dir, *SOT_PATHS):
        print("[digest] no SoT changes proposed; advancing cursor")
        gitutil.run(["git", "checkout", "--", *SOT_PATHS], cfg.repo_dir, check=False)
        state.set_cursor(cfg.state_dir, newest)
        return

    # 4. Branch → commit → push → PR → ping.
    # Claude's edits are uncommitted in the working tree on `base`. `git checkout -B`
    # carries those working-tree changes onto the new branch (no stash needed — and
    # `git stash -- <paths>` silently skips *untracked* new files like a fresh decision).
    branch = _branch_name(now)
    gitutil.run(["git", "checkout", "-B", branch], cfg.repo_dir)
    gitutil.commit_paths(cfg.repo_dir, f"digest: propose SoT updates ({now:%Y-%m-%d %H:%M} UTC)", *SOT_PATHS)
    gitutil.push(cfg.repo_dir, branch)

    pr_body = (
        f"Auto-proposed by the SoT digest from team chat.\n\n"
        f"{summary}\n\n"
        f"---\n_Reviewed by PM. Merge = SoT updated. Close = discard. "
        f"Contract changes are NOT in this PR — open a separate `contracts/` PR for those._"
    )
    pr_url = gitutil.open_pr(
        cfg.repo_dir, cfg.github_repo, cfg.base_branch, branch,
        title=f"SoT digest — {now:%Y-%m-%d %H:%M} UTC",
        body=pr_body, labels=["digest", "sot"],
    )

    # 5. Ping + advance cursor + return to base.
    ping_pm(cfg.webhook_url, cfg.pm_discord_id, pr_url, summary)
    state.set_cursor(cfg.state_dir, newest)
    gitutil.run(["git", "checkout", cfg.base_branch], cfg.repo_dir, check=False)


def main() -> None:
    run(Config.load())


if __name__ == "__main__":
    main()

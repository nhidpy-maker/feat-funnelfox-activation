"""Thin, predictable wrappers around git and gh. No magic — every command is logged."""
from __future__ import annotations

import subprocess
from pathlib import Path


def run(args: list[str], cwd: Path, check: bool = True) -> str:
    print("$", " ".join(args))
    res = subprocess.run(args, cwd=str(cwd), capture_output=True, text=True)
    if res.stdout.strip():
        print(res.stdout.rstrip())
    if res.stderr.strip():
        print(res.stderr.rstrip())
    if check and res.returncode != 0:
        raise RuntimeError(f"command failed ({res.returncode}): {' '.join(args)}")
    return res.stdout.strip()


def current_branch(repo: Path) -> str:
    return run(["git", "rev-parse", "--abbrev-ref", "HEAD"], repo)


def has_changes(repo: Path, *paths: str) -> bool:
    """True if `git status --porcelain` reports anything under the given paths."""
    out = run(["git", "status", "--porcelain", "--", *paths], repo, check=False)
    return bool(out.strip())


def checkout_new_branch(repo: Path, base: str, branch: str) -> None:
    run(["git", "fetch", "origin", base], repo, check=False)
    run(["git", "checkout", base], repo, check=False)
    run(["git", "pull", "--ff-only", "origin", base], repo, check=False)
    run(["git", "checkout", "-B", branch], repo)


def commit_paths(repo: Path, message: str, *paths: str) -> None:
    run(["git", "add", "--", *paths], repo)
    run(["git", "commit", "-m", message], repo)


def push(repo: Path, branch: str) -> None:
    run(["git", "push", "-u", "origin", branch, "--force-with-lease"], repo)


def open_pr(repo: Path, github_repo: str, base: str, branch: str,
            title: str, body: str, labels: list[str]) -> str:
    """Create a PR via gh and return its URL. Labels are best-effort (a missing
    label must never block the PR)."""
    url = run(["gh", "pr", "create",
               "--repo", github_repo,
               "--base", base,
               "--head", branch,
               "--title", title,
               "--body", body], repo)
    if labels:
        args = ["gh", "pr", "edit", url, "--repo", github_repo]
        for lab in labels:
            args += ["--add-label", lab]
        run(args, repo, check=False)  # don't fail the run if a label is absent
    return url

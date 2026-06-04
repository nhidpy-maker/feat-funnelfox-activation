#!/usr/bin/env bash
# One-time VPS setup for the etcontext bot + digest.
# Run as a sudo-capable user on a fresh Ubuntu/Debian box.
set -euo pipefail

REPO_URL="${1:?usage: install-vps.sh <git-clone-url>}"
DEST=/srv/english-tutor-context

echo "==> System deps (python, git, gh, claude prerequisites)"
sudo apt-get update -y
sudo apt-get install -y python3 python3-venv git curl
# GitHub CLI
type gh >/dev/null 2>&1 || {
  curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
  echo "deb [signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    | sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
  sudo apt-get update -y && sudo apt-get install -y gh
}
# Claude Code CLI
type claude >/dev/null 2>&1 || curl -fsSL https://claude.ai/install.sh | bash

echo "==> Service user + clone"
id etcontext >/dev/null 2>&1 || sudo useradd --system --create-home --shell /bin/bash etcontext
sudo git clone "$REPO_URL" "$DEST" 2>/dev/null || (cd "$DEST" && sudo git pull)
sudo chown -R etcontext:etcontext "$DEST"

echo "==> Python venv"
sudo -u etcontext python3 -m venv "$DEST/tooling/.venv"
sudo -u etcontext "$DEST/tooling/.venv/bin/pip" install -r "$DEST/tooling/requirements.txt"

echo "==> .env"
[ -f "$DEST/tooling/.env" ] || sudo -u etcontext cp "$DEST/tooling/.env.example" "$DEST/tooling/.env"
echo "    ! Edit $DEST/tooling/.env with your tokens before starting."

echo "==> Authenticate gh + claude as the etcontext user (interactive):"
echo "    sudo -u etcontext gh auth login"
echo "    sudo -u etcontext claude   # log in once, then exit"

echo "==> Install systemd units"
sudo cp "$DEST"/tooling/deploy/etcontext-*.service /etc/systemd/system/
sudo cp "$DEST"/tooling/deploy/etcontext-*.timer   /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now etcontext-bot.service
sudo systemctl enable --now etcontext-digest.timer

echo "==> Done. Check:"
echo "    systemctl status etcontext-bot"
echo "    systemctl list-timers etcontext-digest.timer"
echo "    journalctl -u etcontext-bot -f"

#!/usr/bin/env bash
# Chạy 1 lần sau khi clone repo app: clone SoT cạnh + bật auto-sync.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
git config core.hooksPath .githooks
bash scripts/sot-sync.sh
echo "[setup-sot] Xong. Từ giờ mỗi 'git pull' repo app sẽ tự kéo SoT mới nhất."

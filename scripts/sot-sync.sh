#!/usr/bin/env bash
# Đồng bộ Source of Truth (SoT) — clone cạnh repo app nếu chưa có, hoặc pull mới nhất.
set -euo pipefail
SOT_URL="https://github.com/Apero-Vibecode/vsl-app-iip505-languoso-sot.git"
APP_ROOT="$(git rev-parse --show-toplevel)"
SOT_DIR="$(dirname "$APP_ROOT")/vsl-app-iip505-languoso-sot"
if [ -d "$SOT_DIR/.git" ]; then
  git -C "$SOT_DIR" pull --ff-only --quiet && echo "[sot-sync] updated → $SOT_DIR"
else
  git clone --quiet "$SOT_URL" "$SOT_DIR" && echo "[sot-sync] cloned → $SOT_DIR"
fi

#!/usr/bin/env bash
# One-time setup to run etcontext on a macOS machine (e.g. an always-on Mac mini).
# Uses launchd (the Mac equivalent of systemd): the bot stays up + restarts on crash,
# the digest fires hourly. Survives reboot.
#
# Run it from anywhere:  bash tooling/deploy/install-mac.sh
set -euo pipefail

# Resolve the repo root = three levels up from this script (tooling/deploy/ -> repo).
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"
VENV="$REPO/tooling/.venv"
PYTHON="$VENV/bin/python"
LOGDIR="$REPO/tooling/.state/logs"
LAUNCH="$HOME/Library/LaunchAgents"

echo "==> Repo: $REPO"
mkdir -p "$LOGDIR" "$LAUNCH"

echo "==> Python venv + deps"
python3 -m venv "$VENV"
"$VENV/bin/pip" install -q --upgrade pip
"$VENV/bin/pip" install -q -r "$REPO/tooling/requirements.txt"

# python.org Python on macOS ships without CA certs in OpenSSL's default location,
# so aiohttp/discord fail with CERTIFICATE_VERIFY_FAILED. Point SSL at certifi's bundle.
CERTIFI="$("$PYTHON" -c 'import certifi; print(certifi.where())')"
echo "    SSL cert bundle: $CERTIFI"

echo "==> .env"
if [ ! -f "$REPO/tooling/.env" ]; then
  cp "$REPO/tooling/.env.example" "$REPO/tooling/.env"
  echo "    Created tooling/.env — EDIT IT with your tokens before the bot will work."
fi

echo "==> Checking prerequisites"
command -v gh     >/dev/null || echo "    ! gh not found  — install: brew install gh ; then: gh auth login"
command -v claude >/dev/null || echo "    ! claude not found — install Claude Code, then run 'claude' once to log in"

# ── launchd: the bot (always-on) ────────────────────────────────────────────
BOT_PLIST="$LAUNCH/com.languoso.sot-bot.plist"
cat > "$BOT_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.languoso.sot-bot</string>
  <key>ProgramArguments</key>
    <array><string>$PYTHON</string><string>-m</string><string>etcontext.discord_bot</string></array>
  <key>WorkingDirectory</key><string>$REPO</string>
  <key>EnvironmentVariables</key>
    <dict>
      <key>PYTHONPATH</key><string>$REPO/tooling/src</string>
      <key>PYTHONUNBUFFERED</key><string>1</string>
      <key>PATH</key><string>$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string>
      <key>SSL_CERT_FILE</key><string>$CERTIFI</string>
    </dict>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>$LOGDIR/bot.log</string>
  <key>StandardErrorPath</key><string>$LOGDIR/bot.err.log</string>
</dict></plist>
PLIST

# ── launchd: the digest (hourly; exits fast if no new chat) ──────────────────
DIGEST_PLIST="$LAUNCH/com.languoso.sot-digest.plist"
cat > "$DIGEST_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>com.languoso.sot-digest</string>
  <key>ProgramArguments</key>
    <array><string>$PYTHON</string><string>-m</string><string>etcontext.digest</string></array>
  <key>WorkingDirectory</key><string>$REPO</string>
  <key>EnvironmentVariables</key>
    <dict>
      <key>PYTHONPATH</key><string>$REPO/tooling/src</string>
      <key>PYTHONUNBUFFERED</key><string>1</string>
      <key>PATH</key><string>$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string>
      <key>SSL_CERT_FILE</key><string>$CERTIFI</string>
    </dict>
  <key>StartInterval</key><integer>3600</integer>
  <key>RunAtLoad</key><false/>
  <key>StandardOutPath</key><string>$LOGDIR/digest.log</string>
  <key>StandardErrorPath</key><string>$LOGDIR/digest.err.log</string>
</dict></plist>
PLIST

echo "==> Loading launchd agents"
launchctl unload "$BOT_PLIST"    2>/dev/null || true
launchctl unload "$DIGEST_PLIST" 2>/dev/null || true
launchctl load -w "$BOT_PLIST"
launchctl load -w "$DIGEST_PLIST"

cat <<DONE

==> Done.
   Bot + digest are installed as launchd agents (start on login, restart on crash).

   Useful commands:
     tail -f $LOGDIR/bot.log              # watch the bot ingest messages
     tail -f $LOGDIR/digest.log           # watch digest runs
     launchctl list | grep languoso       # are they loaded?
     $PYTHON -m etcontext.digest          # run one digest pass right now (needs PYTHONPATH)

   To STOP:    launchctl unload $BOT_PLIST $DIGEST_PLIST
   To RESTART: launchctl unload <plist> && launchctl load -w <plist>

   ! If you haven't yet: edit $REPO/tooling/.env, then:
        launchctl unload $BOT_PLIST && launchctl load -w $BOT_PLIST
DONE

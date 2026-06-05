# tooling/ — the running machinery

Python. Three jobs:

| Module | What it does | How it runs |
|--------|--------------|-------------|
| `etcontext.discord_bot` | Listens to Discord, appends every message to `raw/discord/*.jsonl` | always-on service |
| `etcontext.digest` | Reads new chat → runs `claude -p` (edits SoT) → opens a PR → pings PM | timer (hourly) |
| `etcontext.notify` | The Discord ping with the PR link | called by digest |

## Local dev / dry run

```bash
cd tooling
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env          # fill in tokens

export PYTHONPATH=$PWD/src

# 1) run the bot (Ctrl-C to stop) — needs DISCORD_BOT_TOKEN
python -m etcontext.discord_bot

# 2) run one digest pass manually — needs gh + claude logged in, REPO_DIR set
python -m etcontext.digest
```

## Prerequisites the digest needs on the host
- `gh` authenticated (`gh auth login`) — to open PRs.
- `claude` authenticated (run `claude` once interactively) — the digest engine.
- Push access to the repo from the box.

## How the digest decides
- Cursor at `tooling/.state/cursor.json` marks the last processed message.
- It only advances on success, so a crash re-processes the window next run (no lost chat).
- Claude edits files per `prompts/extract.md`. **It is forbidden to touch `contracts/`** —
  it only flags needed contract changes in the PR body for you to act on.

## VPS deploy
See `deploy/install-vps.sh` and the `deploy/etcontext-*.service|timer` units.

## Duyệt PR ngay trên Discord (nút Merge/Close)
Mỗi ping ở `#sot-review` kèm nút **✅ Merge** / **❌ Close**. Chỉ PM (`PM_DISCORD_ID`) bấm được;
Merge bị chặn nếu CI chưa xanh (`gh pr checks`). Xử lý ở `discord_bot.on_interaction`.

"""etcontext — keeps one app's Source of Truth in sync with team chat.

Pipeline:  Discord  ─bot→  raw/*.jsonl  ─digest→  Claude edits SoT  ─→  PR  ─→  PM approves.

Modules:
  config       env-driven settings (swap .env, not code)
  discord_bot  listens to channels, appends every message to raw/discord/*.jsonl
  raw_store    read/write the raw message log
  state        cursor tracking which messages have already been digested
  digest       orchestrator: gather new chat → run Claude → open a PR
  notify       pings the PM in #sot-review with the PR link
  gitutil      thin wrappers around git / gh
"""

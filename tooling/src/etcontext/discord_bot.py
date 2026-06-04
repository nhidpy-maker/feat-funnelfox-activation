"""Discord ingest bot — the CAPTURE layer.

Listens to the configured channels and appends every human message to
raw/discord/<channel>/<date>.jsonl. It does NOT interpret anything; interpretation
is the digest's job. Run it as a long-lived service (see scripts/systemd/).

Setup checklist (one time):
  1. Discord Developer Portal → New Application → Bot → Reset Token → put in .env.
  2. Bot → Privileged Gateway Intents → enable MESSAGE CONTENT INTENT.
  3. OAuth2 → URL Generator → scopes: bot; perms: Read Messages/View Channels,
     Read Message History → open URL, invite bot to your server.
"""
from __future__ import annotations

import discord

from .config import Config
from .raw_store import RawMessage, append


def build_client(cfg: Config) -> discord.Client:
    intents = discord.Intents.default()
    intents.message_content = True
    client = discord.Client(intents=intents)

    @client.event
    async def on_ready() -> None:
        watching = cfg.channel_ids or "ALL visible channels"
        print(f"[bot] logged in as {client.user} — watching {watching}")
        for g in client.guilds:
            visible = [c.id for c in g.text_channels]
            print(f"[bot] in guild '{g.name}' ({g.id}); can see {len(visible)} text channels")
            missing = [i for i in cfg.channel_ids if i not in visible]
            if missing:
                print(f"[bot]   ⚠️ configured IDs NOT visible here: {missing}")

    @client.event
    async def on_message(message: discord.Message) -> None:
        if message.author.bot:
            return  # ignore bots (incl. ourselves and the digest's pings)
        if cfg.channel_ids and message.channel.id not in cfg.channel_ids:
            return
        msg = RawMessage(
            id=str(message.id),
            ts=message.created_at.astimezone().isoformat(),
            channel=getattr(message.channel, "name", str(message.channel.id)),
            channel_id=message.channel.id,
            author=str(message.author),
            author_id=message.author.id,
            content=message.content or "",
            reply_to=str(message.reference.message_id) if message.reference else None,
        )
        path = append(cfg.raw_dir, msg)
        print(f"[bot] saved {msg.id} → {path}")

    return client


def main() -> None:
    cfg = Config.load()
    if not cfg.discord_token:
        raise SystemExit("DISCORD_BOT_TOKEN is not set (see .env.example)")
    build_client(cfg).run(cfg.discord_token)


if __name__ == "__main__":
    main()

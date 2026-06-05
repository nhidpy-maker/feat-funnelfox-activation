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

import asyncio

import discord

from .config import Config
from .raw_store import RawMessage, append


async def _run(*args: str) -> tuple[int, str]:
    """Run a command async, return (returncode, combined output)."""
    proc = await asyncio.create_subprocess_exec(
        *args, stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.STDOUT)
    out, _ = await proc.communicate()
    rc = proc.returncode if proc.returncode is not None else -1
    return rc, out.decode(errors="replace").strip()


async def _handle_pr_action(cfg: Config, action: str, pr: str) -> str:
    """Merge or close a PR via gh. Merge is gated on CI being green."""
    repo = cfg.github_repo
    if action == "close":
        rc, out = await _run("gh", "pr", "close", pr, "--repo", repo, "--delete-branch")
        return f"❌ Đã đóng PR #{pr}." if rc == 0 else f"⚠️ Đóng PR #{pr} lỗi:\n```{out[-500:]}```"
    if action == "merge":
        # CI gate: don't merge if checks are failing/pending (allow when there are none).
        rc, out = await _run("gh", "pr", "checks", pr, "--repo", repo)
        if rc != 0 and "no check" not in out.lower():
            return (f"🚫 PR #{pr} **chưa merge** — CI chưa xanh:\n```{out[-400:]}```\n"
                    f"Sửa cho xanh rồi bấm lại, hoặc merge tay trên GitHub nếu muốn cưỡng bức.")
        rc, out = await _run("gh", "pr", "merge", pr, "--repo", repo, "--merge", "--delete-branch")
        return f"✅ Đã merge PR #{pr} vào main." if rc == 0 else f"⚠️ Merge PR #{pr} lỗi:\n```{out[-500:]}```"
    return f"Lệnh không hiểu: {action}"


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

    @client.event
    async def on_interaction(interaction: discord.Interaction) -> None:
        # Handle the ✅ Merge / ❌ Close buttons on the digest's #sot-review pings.
        if interaction.type != discord.InteractionType.component:
            return
        cid = (interaction.data or {}).get("custom_id", "")
        if not cid.startswith("sot:"):
            return
        if cfg.pm_discord_id and str(interaction.user.id) != cfg.pm_discord_id:
            await interaction.response.send_message("⛔ Chỉ PM được duyệt PR.", ephemeral=True)
            return
        try:
            _, action, pr = cid.split(":")
        except ValueError:
            return
        await interaction.response.defer()  # gh có thể mất >3s
        print(f"[bot] PR action by PM: {action} #{pr}")
        result = await _handle_pr_action(cfg, action, pr)
        # vô hiệu hoá 2 nút sau khi xử lý xong, để khỏi bấm lại
        try:
            await interaction.message.edit(view=None)
        except Exception:
            pass
        await interaction.followup.send(result)

    return client


def main() -> None:
    cfg = Config.load()
    if not cfg.discord_token:
        raise SystemExit("DISCORD_BOT_TOKEN is not set (see .env.example)")
    build_client(cfg).run(cfg.discord_token)


if __name__ == "__main__":
    main()

"""Ping the PM in #sot-review with the PR + ✅ Merge / ❌ Close buttons.

Posts AS the bot (Bot token REST), not via a plain webhook, so that button clicks
are delivered to our bot app's gateway (handled in discord_bot.on_interaction).
Falls back to the webhook (no buttons) if the bot channel isn't configured.
"""
from __future__ import annotations

import re

import requests

_API = "https://discord.com/api/v10"


def _pr_number(pr_url: str) -> str | None:
    m = re.search(r"/pull/(\d+)", pr_url)
    return m.group(1) if m else None


def _content(pm_id: str, pr_url: str, summary: str) -> str:
    mention = f"<@{pm_id}> " if pm_id else ""
    body = summary.strip()
    if len(body) > 1400:
        body = body[:1400] + "\n… (chi tiết trong PR)"
    return (f"{mention}📥 **Đề xuất cập nhật SoT**\n{body}\n\n"
            f"👉 {pr_url}\n_Bấm nút bên dưới để duyệt — hoặc mở PR trên GitHub._")


def ping_pm(cfg, pr_url: str, summary: str) -> None:
    pr = _pr_number(pr_url)
    content = _content(cfg.pm_discord_id, pr_url, summary)

    # Preferred path: post as the bot with Merge/Close buttons.
    if cfg.discord_token and cfg.sot_review_channel_id and pr:
        payload = {
            "content": content,
            "allowed_mentions": {"parse": ["users"]},
            "components": [{
                "type": 1,
                "components": [
                    {"type": 2, "style": 3, "label": "✅ Merge", "custom_id": f"sot:merge:{pr}"},
                    {"type": 2, "style": 4, "label": "❌ Close", "custom_id": f"sot:close:{pr}"},
                ],
            }],
        }
        resp = requests.post(
            f"{_API}/channels/{cfg.sot_review_channel_id}/messages",
            headers={"Authorization": f"Bot {cfg.discord_token}",
                     "Content-Type": "application/json"},
            json=payload,
        )
        if resp.ok:
            print(f"[notify] posted PR #{pr} with buttons → #sot-review")
            return
        print(f"[notify] bot post failed ({resp.status_code}): {resp.text[:200]} — falling back to webhook")

    # Fallback: plain webhook (no buttons).
    if cfg.webhook_url:
        requests.post(cfg.webhook_url, json={"content": content,
                                             "allowed_mentions": {"parse": ["users"]}}).raise_for_status()
        print(f"[notify] pinged PM via webhook about {pr_url}")
    else:
        print("[notify] no bot channel & no webhook configured; skipping ping")

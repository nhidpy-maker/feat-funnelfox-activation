"""Ping the PM in #sot-review via a Discord webhook."""
from __future__ import annotations

import requests


def ping_pm(webhook_url: str, pm_id: str, pr_url: str, summary: str) -> None:
    if not webhook_url:
        print("[notify] no webhook configured; skipping ping")
        return
    mention = f"<@{pm_id}> " if pm_id else ""
    # Discord hard-caps messages at 2000 chars.
    body = summary.strip()
    if len(body) > 1400:
        body = body[:1400] + "\n… (full detail in the PR)"
    content = (
        f"{mention}📥 **Đề xuất cập nhật SoT từ chat**\n"
        f"{body}\n\n"
        f"👉 Duyệt tại: {pr_url}\n"
        f"_Merge PR = SoT được cập nhật. Đóng PR = bỏ qua._"
    )
    resp = requests.post(webhook_url, json={"content": content,
                                            "allowed_mentions": {"parse": ["users"]}})
    resp.raise_for_status()
    print(f"[notify] pinged PM about {pr_url}")

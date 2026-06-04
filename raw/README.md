# raw/ — the CAPTURE layer (provenance only)

The Discord bot appends every message here as JSON lines:

```
raw/discord/<channel-name>/<YYYY-MM-DD>.jsonl
```

**Rules**
- Append-only. Never edit by hand.
- Agents do **not** read this to *act* — only the digest reads it, to *propose* SoT
  changes that you approve. Decisions live in `decisions/`, not here.
- Each decision/spec change in the SoT cites the message ids here, so you can always
  trace "why is the SoT like this?" back to the exact chat.

**Scaling note:** this folder grows forever. Fine for months. Later you may move it to
its own repo or off-git storage (S3 / VPS disk). The system doesn't depend on it being
in this repo — only the digest's path config points here.

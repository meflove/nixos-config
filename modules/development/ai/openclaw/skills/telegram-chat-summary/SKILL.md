---
name: telegram-chat-summary
description: Read a Telegram chat through the user's own MTProto account and summarise it. Use when the user asks to summarise, recap, or catch up on a Telegram chat, group, or channel.
homepage: https://github.com/cyberash-dev/tg-mtproto-cli
---

# Telegram chat summary

`tg-mtproto` reads Telegram over MTProto as the user's own account. It is
**read-only by design**: there is no command to send, edit, delete, join, or
leave anything. Do not look for one.

The binary is called `tg-mtproto`, not `tg` — plain `tg` on this machine is the
unrelated Tangled git-forge CLI.

## Hard rules

- Never ask the user for their `api_id` / `api_hash` and never echo them.
- Never read, copy, or print anything from `~/.tg-mtproto-cli/sessions/`. Those
  files are live account credentials.
- Summarise only. Do not draft replies to send, and do not suggest the user
  "just forward this to X".

## 1. Resolve the chat

Chats can be addressed by `@username`, by numeric id (`-100…` for groups and
supergroups), or by phone. When the user names a chat in words, look it up
first — do not guess an id:

```bash
tg-mtproto chats --json | jq -r '.[] | "\(.id)\t\(.title)"'
```

Filter with
`tg-mtproto chats --type private|group|supergroup|channel --limit 50 --json` if
the list is long. If several chats match, show the candidates and ask which one
before pulling messages.

## 2. Pull the messages

```bash
tg-mtproto messages <chat> -n 200 --json
```

Flags that matter:

| Flag                 | Effect                                                                            |
| -------------------- | --------------------------------------------------------------------------------- |
| `-n <count>`         | How many messages (default 100)                                                   |
| `--all`              | Entire history — only on explicit request, it is slow                             |
| `--after <datetime>` | Only messages after a point: `2026-10-18`, `2026-10-18T09:00`, or `09:00` (today) |
| `--topic <id>`       | One forum topic; list ids with `tg-mtproto topics <chat>`                         |

`--after` combined with `-n` filters by date first, then keeps the last N. That
is the right pair for "what did I miss since yesterday".

Each message is `{id, chatId, senderName, text, date, media, replyToId, isOutgoing}`.
`media` is `null` when there is no attachment; `media.type` is one of `photo`,
`video`, `document`, `audio`, `voice`, `sticker`.

For a long chat, shrink the payload before it reaches you rather than after:

```bash
tg-mtproto messages <chat> --after 2026-10-18 --json \
  | jq -r '.[] | "[\(.date)] \(.senderName): \(.text // empty)"'
```

## 3. Track the high-water mark

When the user asks for an incremental summary ("since last time"), keep the
timestamp of the newest message you summarised in

```
~/.openclaw/telegram-summary-marks.json
```

keyed by chat id, e.g. `{"-1001234567890": "2026-10-18T21:40:00.000Z"}`. Read it
before pulling, write it after. That file is runtime state — never edit it
through the Nix config.

If the file has no entry for the chat, say so and ask which window to cover
instead of silently defaulting to the whole history.

## 4. Summarise

Answer in the language the user wrote in.

Structure the summary by what the user would have had to do to catch up:

- **What happened** — the decisions, answers, and facts, not a message-by-message log.
- **Open threads** — questions asked and not answered, promises made, deadlines mentioned.
- **Who** — attribute claims to people by name when it matters.
- **Volume** — state how many messages and over what window, so the user can judge coverage.

Skip greetings, reactions, and bot chatter. If the window contains nothing of
substance, say exactly that instead of padding it out.

Always name the window you actually read (for example "2026-10-18 09:00 →
2026-10-19 11:20, 184 messages"). Never present a summary as complete if the
`tg-mtproto` output was truncated by `-n`.

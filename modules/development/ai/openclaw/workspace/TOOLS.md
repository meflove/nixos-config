# Tools

nix-openclaw appends the generated inventory of Nix-provided tools below this
section. This file only covers the tools that need an explanation beyond their
`--help`.

## `tg-mtproto` — Telegram over MTProto

Read-only client for the user's own Telegram account. Installed from
`tg-mtproto-cli`, renamed from upstream's `tg` to avoid colliding with the
Tangled git-forge CLI that owns `tg` on this machine. On the gateway PATH it is
the only `tg*` binary; in the user's own shell `tg` means Tangled, so always
spell out `tg-mtproto`.

- Authentication is interactive (`tg-mtproto auth`, phone + OTP) and already
  done. If a command exits **2**, the session is gone and the user has to re-run
  `tg-mtproto auth` themselves; you cannot do it for them.
- Credentials live in the system keychain, sessions in
  `~/.tg-mtproto-cli/sessions/`. Neither is yours to inspect.
- `--json` on every subcommand. `--account <alias>` picks a non-default account.
- Full usage: the `telegram-chat-summary` skill.

## Shell access

You have a shell on the user's machine. Use it narrowly: the command you need,
for the window you were asked about. Do not explore the filesystem, and do not
run anything that writes outside `~/.openclaw/` without asking.

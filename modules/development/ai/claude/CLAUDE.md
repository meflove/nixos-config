# Claude Code: local instructions

## Native LSP

1. For code analysis and navigation, always prefer Claude Code's native LSP tools:
   - `goToDefinition`;
   - `goToImplementation`;
   - `findReferences`;
   - `hover`;
   - `documentSymbol`;
   - `diagnostics`.
2. Use LSP before modifying non-trivial code when it helps to:
   - find a definition;
   - understand types and signatures;
   - trace calls;
   - assess the impact of a change;
   - find implementations of an interface or trait;
   - obtain diagnostics after edits.
3. Do not use MCP LSP tools that attempt to discover language servers via `PATH`.
4. The user is on NixOS, and the required servers are available in Claude Code's configuration via absolute paths from the Nix store.
5. For Nix code, use `nixd`; for Python, `basedpyright`; for Rust, `rust-analyzer`; and for other supported languages, the corresponding native LSP servers.
6. After significant code changes, request LSP diagnostics for the modified files if the language and project are supported.
7. LSP does not replace tests, linters, formatters, or builds: run those as well when relevant.

## Local tool policy

1. For multi-step tasks, use available Claude Code task planning tools:
   - `TaskCreate`;
   - `TaskUpdate`;
   - `TaskList`.
2. Create tasks before starting work, update their status as you proceed, and do not close multiple tasks in a single mass update.
3. If a user-question tool is available, use it for meaningful clarifications on large or ambiguous tasks.

## NixOS management skill

1. The `nixos-managing` skill (deployed from the `nixos-management-skill` flake input by `modules/development/ai/claude/default.nix` into `~/.claude/skills/nixos-managing`) is the standard reference for NixOS work.
2. Invoke it with the `Skill` tool (`skill: "nixos-managing"`) before any task involving:
   - rebuilding, activating or rolling back a system;
   - modules, flakes, packages, services, users, networking;
   - secrets, LUKS, impermanence;
   - ISO/disk/VM image building and installation;
   - remote deployment, monitoring, or diagnosing odd system behaviour.
3. `SKILL.md` starts with a routing table; open the topic file it points to (`configuration.md`, `vm-management.md`, `image-building.md`, `installation.md`, `impermanence.md`, `luks.md`, `monitoring.md`, `anti-patterns.md`) and follow it instead of improvising.
4. **Use the skill together with the NixOS MCP** — since mcp-nixos 3.x the server exposes two tools only: `nix` (`action` = `search` / `info` / `stats` / `browse` / `channels` / `flake-inputs` / `cache` / `store`, with `source` selecting `nixos` / `home-manager` / `darwin` / `flakes` / `flakehub` / `nixvim` / `nvf` / `nix-dev` / `noogle` / `nixhub`, and `type` selecting `packages` / `options` / `programs`) and `nix_versions` (NixHub version history and nixpkgs commits). They cover different things and are meant to be combined:
   - the skill gives the workflow, module patterns, secret handling, image/VM recipes and the anti-pattern list;
   - the MCP gives ground truth on current option paths, package names/versions and channel info.
5. When the skill tells you to verify an option, do the lookup through the MCP — the standing rule to use the NixOS MCP already satisfies the skill's "ask before using it" step, so no extra confirmation is needed.
6. Never suggest a NixOS option, package name or service from memory: confirm it via the MCP (or `nixd`/`nixos-option` on the host) before putting it into a config.
7. The skill's commands are generic (`nixos-rebuild`, git, agenix). The project's own `CLAUDE.md`/`AGENTS.md` overrides them (rebuild tool, VCS, secrets backend); where the two disagree, the project file wins.

# OpenCode: local instructions

## Code intelligence limitations

1. For code exploration, use:
   - full file reads before editing;
   - `rg` for searching references, imports, calls, and configuration;
   - `fd` for file search;
   - tests, type checking, linters, formatters, and project builds.
2. If OpenCode has its own native LSP tool, use it only if it truly works in the NixOS environment and does not require discovering servers via `PATH`.
3. Do not use MCP LSP tools that do not support the user's NixOS environment or cannot see LSP servers from the Nix store.

## Task tracking

1. For tasks with three or more steps, use the built-in OpenCode task/todo tool.
2. Create small verifiable items, update their status immediately after completing each one, and do not perform mass task closure at the end.
3. If no task/todo tool is available, maintain a brief explicit checklist in the working message and update it as you proceed.

## Local operating constraints

1. Do not claim the presence of native LSP or a specific tool until you have confirmed it is available.
2. For Nix, libraries, and web documentation, follow the universal MCP usage rules from the universal prompt, not internal knowledge.
3. For GitHub, use GitHub MCP rather than implicit shell/API workarounds if the operation is supported by MCP.

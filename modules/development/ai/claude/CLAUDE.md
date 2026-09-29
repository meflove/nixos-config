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

# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) and any other AI
agents working in this repository. It is also exposed as `AGENTS.md` (a
symlink to this file) for tooling that reads that filename.

**This repo uses JJ (jujutsu, colocated with git) as vcs backend!**

Personal NixOS config: NixOS unstable + Lix, flake-parts, single host
`nixos-pc` (user `angeldust`, x86_64-linux, stateVersion 26.05). Focused on
gaming, development, and an Umbriel (wlroots) + Noctalia Wayland desktop.
Niri, Hyprland and the old waybar/vicinae/dunst/hyprlock stack remain as
modules but are not enabled on the host.

**Key architectural decisions:**

- **Lix** as the Nix implementation (via `lix` + `lix-module` inputs).
- **flake-parts** as the flake framework; per-system output lives in `modules/parts/`.
- **`flake.nix` is generated** (flake-file): inputs are declared as
  `flake-file.inputs` blocks co-located with the code that uses them
  (`modules/parts/*` for core inputs and per-part deps, each module for
  its own deps) and are deduplicated into the single `flake.nix`. Regenerate
  with `write-all` (writes inputs **and** generated files) or
  `nix run .#write-flake` (flake only) — never edit `flake.nix` by hand.
- **import-tree** auto-discovers every `*.nix` file under `modules/`,
  `configurations/`, `files/` and `shells/` — both directory `default.nix` and
  flat `<name>.nix` files (most modules are flat now), skipping anything whose
  basename starts with `_`. No manual imports. (`hosts/` was folded into
  `configurations/`; the directory is gone.)
- **den** (`github:denful/den`) as the composition framework: hosts select aspects via `angl.hosts.<name>.includes`; each module registers its own `angl.<category>.<name>` aspect directly. See `### den` below.
- **Unified modules**: a single module can configure both NixOS and Home Manager via the `hm` alias (see below).
- **Secrets** are managed primarily with **nix-secrets + age**
  (`security.nix-secrets`, one `.enc` file per secret under `nix-secrets/`);
  **sops-nix + age** stays fully wired as a ready second backend
  (`secrets/*.yaml`) — it stays until deliberately removed, not as a
  migration leftover.
- **Packages are external**: there is no local `pkgs/` tree. Custom packages come from external flake inputs and are exposed through overlays (see modules/parts/overlays.nix).

## Common Commands

```bash
# Apply system config via nixos-cli (the `nixos` binary).
# Run from the repo root; Home Manager is bundled into the system build, so these
# apply both NixOS and HM together. Use `nixos`, NOT `nixos-rebuild`.
nixos switch            # build + activate + set as boot default        (alias for `apply`)
nixos boot              # build + set as boot default, do NOT activate   (apply --no-activate)
nixos test              # build + activate now, do NOT change boot        (apply --no-boot)

# Inspect / build without applying
nixos build             # build the configuration to ./result            (apply --no-activate --no-boot --output ./result)
nixos dry-build         # cheap verification that the config evaluates/builds (no store writes)
nixos dry-activate      # show what a switch WOULD do to the running system (apply --dry)
nix eval --raw .#nixosConfigurations.nixos-pc.config.system.build.toplevel.drvPath
                                # full evaluation check (no build, no activation)

# Format everything (treefmt config in modules/parts/formatter.nix) — REQUIRED before commit
nix fmt                 # or: treefmt

# Enter the development shell (glow, sops, prek git-hooks, write-all) — also auto-loaded by direnv
devenv shell

# Regenerate flake.nix from the flake-file.inputs declarations
nix run .#write-flake  # flake.nix only
write-all              # in the devenv shell: flake.nix + generated files (.claude/settings.json)

# Secrets — nix-secrets is the primary backend (CLI is installed system-wide by
# the module; storagePath is set, so no --storage argument is needed)
nix-secrets edit ai/zai_api_key   # add/edit a secret by NAME → nix-secrets/ai/zai_api_key.enc
nix-secrets rekey                 # re-encrypt after changing recipients (all secrets, or list names)
nix-secrets keygen                # generate an age key
# sops-nix — the second secrets backend (secrets/*.yaml; .sops.yaml defines age recipients)
sops secrets/secrets.yaml
sops secrets/ssh-gpg/hosts/angeldust-ssh.yaml
sops secrets/ssh-gpg/hosts/nixos-pc-ssh.yaml
sops secrets/ssh-gpg/hosts/angeldust-gpg.yaml
sops-update-keys        # custom script: updates sops recipients across all secret files
```

### Formatting & git hooks

- `nix fmt` (treefmt, `modules/parts/formatter.nix`): for `*.nix` — alejandra →
  pedantix (arg sorting, preset `nixos-module`) → statix → deadnix
  (`--no-underscore`); plus prettier (`*.md`), jsonfmt, kdlfmt (behind the
  `kdlfmt-with-config` wrapper — indent 2, config generated via HM's `toKDL`),
  ruff-format, taplo, yamlfmt. `secrets/*`, `nix-secrets/*`, `pics/*`,
  `.sops.yaml`, `.gitignore`, `.envrc` are excluded from formatting.
- pedantix cannot parse the `|>` pipe operator (tree-sitter-nix limitation,
  Swarsel/pedantix#19) and exits 2, which would abort treefmt — so it is
  wrapped (`pedantix-forgiving` in `modules/parts/formatter.nix`) to downgrade
  exit 2 to a skip: files using `|>` are left to alejandra/statix/deadnix.
- Git hooks (prek, configured in `shells/default.nix`) are declared for both the
  `pre-commit` and `pre-push` stages (`git-hooks.default_stages`): treefmt (via
  the treefmt-nix wrapper, so hooks share the `nix fmt` config
  from `modules/parts/formatter.nix` — alejandra, pedantix, statix, deadnix and
  the other formatters in one hook), shellcheck, end-of-file-fixer,
  detect-private-keys. shellcheck excludes `.envrc`: devenv generates it and it
  sources a store path, so SC1091 is unavoidable.
- **jj never runs git hooks** (jj-vcs/jj#405), so the `.git/hooks/*` shims only
  fire for real `git` commands. The push gate is the `jj push` alias
  (`modules/development/vcs/jujutsu.nix`):
  `jj util exec -- jj-pre-push --checker prek push` — it computes the bookmarks
  the push would update, checks each target out into the working copy, runs
  `prek run --hook-stage pre-push --from-ref … --to-ref …`, and only on success
  runs `jj git push`. `prek` and `jj-pre-push` come from `home.packages`, so the
  alias works outside the devenv shell; `.pre-commit-config.yaml` is a symlink
  into the store generated by the shell and gitignored — when it is missing,
  jj-pre-push logs "No pre-commit config in this repo" and pushes unchecked.
  With no local bookmark ahead of the remote there is nothing to gate: `jj push`
  (like `jj git push`) has nothing to push.

## Workflow for changes

1. Edit modules / host config.
2. `nix fmt` (hooks also run the formatters on commit).
3. `nixos dry-build` to verify the config still builds. Home Manager config is
   lazily forced, so `system.build.toplevel.drvPath` alone can miss HM errors —
   for HM changes also run
   `nix eval --raw '.#nixosConfigurations.nixos-pc.config.home-manager.users.angeldust.home.activationPackage.drvPath'`.
4. Touched secrets? After changing recipients, rekey: `nix-secrets rekey`
   (nix-secrets) or `sops-update-keys` (sops auto-rekey script from
   `modules/core/secrets/sops-nix.nix`). Sops decryption still verifies with
   `sops -d secrets/secrets.yaml >/dev/null`.
5. **Keep this file in sync.** Any change to architecture, commands, workflows,
   conventions, or the module tree must be reflected in CLAUDE.md in the same
   change — docs must never drift from the config.
6. **Never commit unless the user asks.** The repo is colocated jj; the user
   runs fmt/add/commits themselves — agents must not run `git`/`jj` commands.
   Commit style, when asked to commit: `emoji type(scope): subject`.

## CI

**Primary forge is Tangled**
(`https://tangled.org/angeldust.tngl.sh/nixos-config`); GitHub and Codeberg
are mirrors:

- `.tangled/workflows/mirror.yml` — on push/PR/manual for `main` (engine
  `microvm`, `alpine` image, full clone `depth: 0`) force-pushes `main` to
  GitHub (`git@github.com:meflove/nixos-config.git`) and Codeberg
  (`ssh://git@codeberg.org/angeldust/nixos-config.git`). Requires Tangled
  repo secrets: `GIT_SSH_PRIVATE_KEY` (SSH key authorized on GitHub and
  Codeberg) and `GIT_SSH_KNOWN_HOSTS` (github.com + codeberg.org host keys).
- Legacy mirror hops, kept until the mirrors are archived:
  `.woodpecker/mirror.yml` (Woodpecker hooked to Codeberg; full clone via
  plugin-git `partial: false, depth: 0`; secrets `private_ssh_key` +
  `known_hosts`) force-pushes `main` to GitHub + Tangled, and
  `.github/workflows/mirror-to-codeberg-tangled.yml` mirrors
  GitHub → Codeberg + Tangled.

## Architecture

### Flake entry & build pipeline

`flake.nix` is generated from the `flake-file.inputs` declarations (see key
decisions above) and only carries them plus `outputs = args: import ./lib
args`. The `lib/` directory is the output generator (inspired by
[unazikx/flake](https://github.com/unazikx/flake)):

- **No `lib/`** — the flake entry is a plain generated `flake.nix`: `outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree [ ./configurations ./files ./modules ./shells ])` (declared as `flake-file.outputs` in `modules/parts/flake-file.nix`).
- **`modules/custom/instantiate/nixos.nix`** — the host instantiator: `den.schema.host.config.instantiate = {modules}: nixosSystem { inherit modules; pkgs = (import ../../parts/_lib.nix).mkPkgs { inherit inputs; inherit (host) system; }; specialArgs = { inherit self inputs; lib = lib.extend (import ./_lib.nix inputs); }; }`.
- **`modules/custom/instantiate/_lib.nix`** — extra `lib` helpers (`flattenSecrets`, `flattenAttrsDot`, `flattenAttrsWithSep`, `stylix.mk*`), applied via `lib.extend`.
- **`modules/parts/_lib.nix`** — private flake-level helpers (`mkNativeInputs`,
  `mkPkgs`, project `overlay`); `_`-prefix keeps import-tree from importing it.
  `mkPkgs` runs `inputs.nixpkgs-patcher.lib.patchNixpkgs` over `nixpkgs` before
  importing it, so every `nixpkgs-patch-*` input declared in
  `modules/parts/nixpkgs-patches.nix` (`flake = false`, a `.diff` URL, applied in
  alphabetical order) lands in both the host and the flake-parts pkgs. With no
  patch inputs the patcher returns the source untouched; `pkgs.unstable`/`master`
  in `overlay` stay unpatched, and `nix.settings.nix-path` points at `pkgs.path`,
  so `<nixpkgs>` resolves to the same (possibly patched) tree.

### `den` — aspect-oriented composition

The flake is **den-first** (`github:denful/den`), mirroring
[unazikx/flake](https://github.com/unazikx/flake). `modules/parts/denful.nix`
imports `inputs.den.flakeModules.default`, creates the local namespace `angl`
(`inputs.den.namespace "angl" true`) and wires `__findFile` so `<angl/…>` path
lookups resolve. Key pieces:

- **`den.hosts`** declares machines; **`angl.hosts.<name>.includes`** lists the
  aspects (modules) the host composes.
- **`den.schema.host`/`.user`/`.home`** (`modules/custom/settings.nix`) route a
  host/user/home to its `angl.hosts.<name>` / `angl.users.<name>` /
  `angl.homes.<name>` aspect.
- **There is no module bridge.** Each module file registers its own
  `angl.<category>.<name>` aspect (`{ nixos = <BODY>; homeManager = <BODY>; }`)
  directly; the host then lists that exact path in `includes`. The old
  `flake.nixosModules.<name>` + `angl.modules.<name>` indirection is gone.
- **`den.classes` / `den.policies`** (`modules/custom/classes/`) register output
  buckets (`apps`, `devshell`, `files`, `packages`, `treefmt`, `disko`,
  `diskoUSB`, the `homeManager*` variants) and the routing between them. There is
  no `den.quirks` use in this repo.
- **A route into the `flake` class only lands if it runs in the `flake-system`
  scope** (`den.schema.flake-system.includes`) **and collects from descendant
  scopes** (`collectSubtree = true`). `modules/custom/classes/flake-system.nix`
  does this for `disko`: the host scope only contributes the nixos-side
  `include`, the actual `disko` → `flake` route lives in the flake-system scope
  and is per-host. A route declared in `den.schema.host.includes` silently
  produces nothing, which shows up as `attribute 'nixos-pc' missing` when the
  nixos module imports `self.diskoConfigurations.<host>`.
- **`den.default.includes`** (`modules/parts/denful.nix`) applies batteries:
  `define-user`, `host-aspects`, `hostname`, `inputs'`, `primary-user`, `self'`.

The system builder is `modules/custom/instantiate/nixos.nix`: it overrides
`den.schema.host.instantiate` to call `nixosSystem` with `pkgs` (project
overlays), `specialArgs` and the extended `lib`.

### Hosts

Single host: `configurations/nixos-pc`. `configurations/<name>/default.nix`
declares `den.hosts.x86_64-linux.<name>` and the module list
(`angl.hosts.<name>.includes`). Shape:

```nix
{
  angl,
  ...
}: {
  den.hosts.nixos-pc = {
    system = "x86_64-linux";
    class = "nixos";
    hostName = "nixos-pc";
    flakeDir = "/home/angeldust/.config/nixos-config";
    hostId = "78172da6";
    drives = { main = "..."; zfs = "..."; };
    monitors = [ /* see below */ ];
    users.angeldust.classes = ["homeManager"];
  };

  angl.hosts.nixos-pc.includes = [
    angl.core.users
    angl.cli.shells.fish
    angl.desktop.wm.umbriel # includes noctalia, wayland, zen-browser, xdg
    angl.hardware.nvidia
    /* ... */
  ];

  # NixOS-side extras (aliases, flake-input modules, hostId, home-manager opts)
  angl.hosts.nixos-pc.nixos = { host, ... }: { networking.hostId = host.hostId; /* ... */ };
  # HM-side extras
  angl.users.angeldust.homeManager = { ... }: { home.stateVersion = "26.05"; /* ... */ };

  # disko as a host class lives in ./disko.nix (flate-parts module)
}
```

Adding a module to the host = adding its `angl.<path>` name to `angl.hosts.nixos-pc.includes`.

**Monitors are declared once per host.** `den.hosts.<name>.monitors` is a list of
`{ name; vrr; mode = { width; height; refresh; }; position = [x y]; scale;
primary; hdr; bitdepth; }` entries — only `name` is required; the rest default to
VRR off, preferred mode, automatic position, scale 1, no HDR and 8-bit.
`modules/desktop/wm/_monitors.nix` (a shared helper, not a module) renders that
list into each compositor schema: `monitors.umbriel` → `output.<name>` (VRR/HDR
strings, `focus_at_startup` from `primary`), `monitors.niri` →
`outputs.<name>` (mode record, `position {x;y;}`, boolean
`variable-refresh-rate`), `monitors.hyprland` → `monitorv2[]` (`vrr` 0/1,
`bitdepth`, plus `supports_hdr`/`supports_wide_color` when `hdr`), and
`monitors.primary` → hyprland `cursor.default_monitor`. Workspace→output
bindings stay in the umbriel/niri settings because their workspace names are
compositor-specific.

`disko.nix` takes a `devices` attrset (the host can pass several disks) and returns a `disko.devices` config.

### Desktop session (Umbriel + Noctalia)

The host composes three desktop aspects:

- **`angl.desktop.wm.umbriel`** — compositor, and it `includes`
  `angl.desktop.wm.noctalia`, `angl.desktop.wm.wayland`,
  `angl.desktop.zen-browser` and `angl.desktop.xdg` (which owns `TERMINAL`), so
  the host lists only the WM aspect. `default.nix`
  wires the NixOS/HM modules, `_settings.nix` is the TOML
  `programs.umbriel.settings` attrset, `_binds.nix` is the `[keybinds]` table
  (plus the IPC-based focus-or-spawn and screenshot helpers), `_rules.nix` are
  the `[[window_rule]]` entries. App binds and screenshots prefer Noctalia IPC
  when `programs.noctalia.enable` is set and fall back to grim/slurp and
  hyprlock otherwise.
  **Gamemode** (`Mod+F1`): Umbriel has no scripting layer and no runtime option
  setter — the only way to change compositor settings live is
  `umbriel config-replace <path>`, which swaps the **whole** config, keybinds
  included. So `_gamemode.nix` derives a second complete config from the normal
  settings (master `animation.enabled = false`, blur/shadow off, no rounding,
  `border_width 2`, `layout.gap`/`struts` 0, every `[effects]` selector cleared so
  no shader compiles or paints, and an appended blanket `opacity = 1.0` window
  rule that overrides the 0.85 one in `_rules.nix`); it is written to
  `~/.config/umbriel/gamemode.toml` next to `config.toml`. Each config binds
  `Mod+F1` to the _other_ file's `config-replace`, so the loaded config is the
  toggle state — no state file, and a compositor restart starts normal again.
  The sibling path (not the store path) matters: a config's relative
  `include.optional` entries resolve against the directory of the path passed in,
  so only the `~/.config/umbriel/` location keeps the live `inline.toml` working.
- **`angl.desktop.wm.noctalia`** — the shell (bar, launcher, clipboard,
  notifications, OSD, lock screen, wallpaper). It is HM-only: the flake's
  `homeModules.default` installs the package and the user service, so there is
  no NixOS module import. The bar is a vertical `[bar.default]`; theme, palette,
  font and wallpaper are produced by `stylix.targets.noctalia.enable`
  (`settings.theme`, the `stylix` custom palette and
  `wallpaper.default.path = config.stylix.image`).
- **`angl.desktop.wm.session`** — single shared swayidle definition pulled in
  by the niri and hyprland aspects through `includes`. It picks the display
  command from whichever compositor is enabled (`umbriel msg dpms-*`,
  `niri msg action power-*-monitors`, `hyprctl dispatch dpms`), locks through
  Noctalia when present (else hyprlock), and owns the OpenRGB keyboard/case
  commands. Under Umbriel it is a no-op: Noctalia owns idle and screen-off.

**XDG / portals:** `modules/desktop/xdg.nix` owns the compositor-agnostic part
on the NixOS side — `xdg.portal.enable`, `xdgOpenUsePortal` and the shared
`org.freedesktop.impl.portal.Secret` backend (`config.common`, oo7). Each
compositor aspect adds its own `xdg.portal.extraPortals` and
`config.<session>` on the NixOS side (umbriel: gtk;
hyprland/niri: their nixpkgs modules). Home Manager only owns per-user state
(`xdg.mimeApps`, `xdg.userDirs`, `xdg.terminal-exec`, `xdg.mime`); do not set
`xdg.portal.*` there — the HM block is gated behind `xdg.portal.enable`, which
stays false, so it would be dead code that shadows nothing.

**Wallpaper:** Noctalia draws `config.stylix.image` itself via
`wallpaper.default.path`. The shared `stylix-bg` user service and
`services.awww` live in `modules/desktop/theming.nix` and are gated off while
Noctalia is enabled; other compositors still get the awww-based background.

**Notifications:** Noctalia owns `org.freedesktop.Notifications`, so dunst must
not be enabled alongside it; the same applies to waybar/vicinae/hyprlock, which
Noctalia replaces on this host.

### `modules/parts/`, `files/`, `shells/` (flake-level output)

flake-parts `perSystem` output, auto-imported:

- **`modules/parts/overlays.nix`** — declares its own inputs via `flake-file.inputs` (`nixpkgs`, `chaotic`, `nur`, …; `angeldust-nix-packages` keeps its input subtree on upstream pins via `(import ./_lib.nix).mkNativeInputs`) and defines `self.overlays.default`:
  - pkg sets on `pkgs`: `pkgs.master` (nixpkgs-master), `pkgs.jonhermansen-nur-pkgs`, `pkgs.llm-agents`, `pkgs.nix-gaming`, `pkgs.firefox-addons`;
  - individual packages: `ayugram-desktop`, `freesmlauncher`, `iloader`, `iris`;
  - fixes: `nix` → lix, plus overrides for `nixos-cli`, `nix-update`, `fastfetch` (zfs support) and `yazi` (upstream flake + `oniguruma`).
    Additional input overlays are part of the `_lib.nix` overlay stack that `mkPkgs` applies, so the NixOS pkgs (`modules/custom/instantiate/nixos.nix`) and the perSystem pkgs (`modules/parts/packages.nix`) share one list and provide things like `pkgs.angeldust-pkgs`, `pkgs.nur`, `niri-unstable`. **This is how you reference custom packages — there is no local `pkgs/` directory.**
- **`shells/default.nix`** — devenv shell (`name = "nixland"`), git-hooks, and the `write-all` helper (regenerates `flake.nix` + generated files). `flake.nixConfig` (binary caches, `pipe-operators`, IFD) now lives in `modules/core/nix-config.nix`.
- **`files/default.nix`** — generated-file tree via the `files` input (sini/files): `.claude/settings.json`, a Claude Code PostToolUse hook that runs treefmt on every file Claude edits. `files.generateApp = true` exposes the `write-files` app used by `write-all`.
- **`modules/parts/formatter.nix`** — treefmt programs (see Commands).
- **`modules/parts/packages.nix`** — `root` class: `_module.args.pkgs` comes from the same `_lib.nix` `mkPkgs` as the NixOS host pkgs, with `cudaSupport = true` added through its `config` argument; `perSystem.packages.angeldust-nvimWrap`. NUR is used **only** here, never in the NixOS/HM module system (avoids the `useGlobalPkgs` + NUR-overlay recursion).

### Modules

Auto-discovered by import-tree from `modules/`. Each module file declares its own
`angl.<category>.<name>` aspect — either as a flat `modules/<category>/<name>.nix`
or as `modules/<category>/<name>/default.nix` when it needs sibling files
(workspace docs, skills, helper `_*.nix`). **Discovery is automatic; enabling is
not** — a module only takes effect once its aspect path is added to the host's
`angl.hosts.<name>.includes` list in `configurations/<host>/default.nix`.

```
modules/
├── custom/          # den integration: settings.nix (schema routing), classes/, instantiate/
├── parts/           # flake-level: denful wiring, flake-file, formatter, overlays, packages,
│                    #   nixpkgs-patches, disko, home-manager
├── boot/            # kernel-optimizations (CachyOS LTO), secureboot (lanzaboote),
│                    #   kmscon, bootvine (includes kmscon; runs bootvine inside kmscon on VT12)
├── core/            # nix-config, security, secrets/ (nix-secrets, sops-nix), ssh-gpg,
│                    #   users, system-optimizations, oom-killer, easyeffects,
│                    #   time-locale, usb, debloat
├── hardware/        # nvidia, sound, bluetooth, btrfs, zfs, mouse, iphone, openrgb
├── networking/      # firewall, network-core, network-tools, vpn, zapret (proxy-suite), caddy
├── cli/             # shells/ (fish, nushell), yazi, zellij, atuin, fastfetch, gopass,
│                    #   nix-cli, cli-basic-stuff, fsel, iris, otter-launcher
├── desktop/         # wm/ (umbriel, noctalia, session, niri, hyprland, hyprlock,
│                    #   waybar, vicinae, wayland, notifications/ (dunst, mako)),
│                    #   activity-watch, terms/ (ghostty, kitty), gaming, flatpak, theming,
│                    #   zen-browser, communication/ (nixcord), media-tools, music, productivity,
│                    #   torrent, pipewire-soundpad, xdg, icloud-keychain
└── development/     # editor (Neovim via angeldust-nvimWrap), vcs/ (git, jujutsu, tangled),
                     #   direnv, podman, virt-manager, database,
                     #   ai/ (claude, opencode, mcp, openclaw, gemini, ollama)
```

Standard module shape — one file, both sides, registered under its own aspect
path. `modules/cli/gopass.nix` and `modules/development/database.nix` are the
smallest real examples:

```nix
{
  # optional: declare flake inputs next to the code that uses them
  flake-file.inputs.foo.url = "github:owner/foo";

  angl.cli.foo = {
    nixos = {
      config,
      lib,
      ...
    }: {
      programs.foo.enable = true;
    };

    homeManager = {
      pkgs,
      ...
    }: {
      home.packages = [pkgs.foo];
    };
  };
}
```

Either side may be omitted. The `hm` alias
(`lib.mkAliasOptionModule ["hm"] ["home-manager" "users" "angeldust"]`, declared
in `configurations/nixos-pc/default.nix`) still works from inside the `nixos`
side for the rare case that needs it, but the `homeManager` section is the normal
Home Manager entry point.

**Special arguments**: at module-file level (flake-parts) — `self`, `inputs`,
`den`, `angl`, `config`, `lib`; inside an aspect body (`nixos` / `homeManager`)
— `config`, `lib`, `pkgs`, `host`, `user`, `inputs`, `self`, plus `osConfig` on
the Home Manager side. den context (`host`, `user`) replaces the old
`lib.hostName` / `lib.userName` / … scalars. The den batteries `self'` /
`inputs'` are declared in `modules/parts/denful.nix` but are only used by
`modules/parts/*`.

### Secrets (nix-secrets primary, sops-nix secondary)

**nix-secrets** ([unnamed-systems/nix-secrets](https://github.com/unnamed-systems/nix-secrets))
is the **primary** secrets provider: everything is declared in the module
system (no side files like `.sops.yaml`), each secret is its own age-encrypted
file, and the module auto-installs the `nix-secrets` CLI system-wide. It is
wired by `modules/core/secrets/nix-secrets.nix`: storage `nix-secrets/` at the repo root
(`storagePath` = `<flakeDir>/nix-secrets`, so CLI calls need no `--storage`),
identity paths (`/var/lib/nix-secrets/key.txt`, the host's SSH ed25519 key,
the user's age and SSH keys), and age recipient aliases `angeldust` /
`nixos-pc` (both are default recipients). `modules/core/ssh-gpg` declares its
SSH/GPG material via nix-secrets.

- **Never write plaintext secrets**; each secret is one file under
  `nix-secrets/`, nested directories matching the secret name
  (`github/github_pat.enc`, `ssh-gpg/users/angeldust/ssh_priv.enc`, …).
- Declare with the `nix-secrets` alias (→ `security.nix-secrets`) and
  `lib.flattenSecrets`, which walks a nested attrset, flattens it with `/`
  and auto-detects config leaves (a leaf is any attrset whose keys are all
  valid per-secret options — nix-secrets' `name`, `generator`, `placeholder`,
  `recipients`, or the shared sops-style ones like `owner`, `mode`,
  `neededForUsers`). Nested names match the storage layout
  (`{ github.pat = {}; }` → key `github/pat`, file `github/pat.enc`):

```nix
nix-secrets.secrets = lib.flattenSecrets {
  ai   = { zai_api_key = { owner = lib.userName; }; };  # → ai/zai_api_key
  pass = { neededForUsers = true; };                    # → pass, usable for users.users
};
```

- Reference at runtime via `config.nix-secrets.secrets."ai/zai_api_key".path`
  (long form `config.security.nix-secrets.secrets.…`); secrets are mounted
  under `/run/nix-secrets/` by default.
- **Templates** render files that combine several secrets: interpolating a
  secret into `content` inserts its placeholder, and the rendered file is
  consumed via `config.nix-secrets.templates."<name>".path`:

```nix
nix-secrets.templates."wireless.conf" = {
  owner = "wpa_supplicant";
  content = ''
    psk_home=${config.nix-secrets.secrets."wifi/Keenetic_home"}
  '';
};
# consumer: networking.wireless.secretsFile = config.nix-secrets.templates."wireless.conf".path;
```

In use: `network-core` (wpa_supplicant `wireless.conf`), `jujutsu`
(`allowed_signers`), `nix-config` (`nix-access-tokens.nix`).

- Workflow: declare the secret in a module → `nix-secrets edit <name>` from
  the repo root (the CLI evaluates the flake itself — no rebuild needed;
  name, not file path) → commit the resulting `.enc` → rebuild to activate.
  After changing recipients: `nix-secrets rekey` (all secrets, or list
  names). Related helpers: `flattenAttrsWithSep <sep>` (purely structural —
  every attrset is recursed into), `flattenAttrsDot` (dot separator, useful
  for browser prefs), `mkStylixImage`.

**sops-nix + age** is the **second, fully working backend** — not scheduled
for removal, it stays until deliberately dropped. `modules/core/secrets/sops-nix.nix`
holds the sops defaults, the `sops-update-keys` auto-rekey script and the
user's SSH-key materialization (`hm.sops.secrets."angl_ssh_priv"` /
`"angl_ssh_pub"` from `secrets/ssh-gpg/hosts/<user>-ssh.yaml`). `.sops.yaml`
defines the same two age recipients (`angeldust`, `nixos-pc`) and encrypts
everything matching `secrets/(ssh-gpg/.*|\w+\.yaml)$`:
`secrets/secrets.yaml` (the sops secrets store) and
`secrets/ssh-gpg/hosts/<user|host>-{ssh,gpg}.yaml` (per-user/host SSH/GPG
material), plus `secrets/ssh-gpg/servers/` for server-specific secrets.

`lib.flattenSecrets` works for both backends, so sops declarations look the
same: `sops.secrets = lib.flattenSecrets { … }` / `hm.sops.secrets = …`,
referenced via `config.sops.secrets."<key>".path` (or `config.hm.sops.secrets.…`
on the Home Manager side) and `config.sops.placeholder."<key>"` inside
`sops.templates`. Several modules (`users`, `nix-config`, `network-core`,
`zapret`, `claude`) declare the same secret in **both** backends — the
active consumers read the nix-secrets paths; flipping a consumer to the sops
path is all it takes to switch backends. After changing `.sops.yaml`
recipients, run `sops-update-keys`.

### OpenClaw (`modules/development/ai/openclaw`)

OpenClaw is deployed through **nix-openclaw** (`github:openclaw/nix-openclaw`),
whose Home Manager module runs the gateway as a systemd **user** service with
state in `~/.openclaw`. The things that are easy to get wrong:

- **OpenClaw's Telegram channel is Bot API only** (a @BotFather token in
  `channels.telegram`). It cannot read the user's personal chats. Reading a real
  account is done by `tg-mtproto-cli` — a third-party, **read-only** MTProto
  client — which the module puts on the gateway PATH with
  `programs.openclaw.runtimePackages` and teaches to the agent with an inline
  skill (`skills/telegram-chat-summary`). The agent shells out to `tg-mtproto`;
  OpenClaw itself never holds the MTProto session.
- **Use `channels.telegram.botToken` as a SecretRef, never `tokenFile`.** nix-secrets
  materialises every secret as a symlink (`/run/nix-secrets/secrets/x` →
  `/run/nix-secrets.d/<gen>/secrets/x`) and OpenClaw reads `tokenFile` with
  `rejectSymlink: true`, so the channel dies at startup with
  `Secret owner account:telegram:default is configured but unavailable
(credential file is unavailable)` and the bot silently never answers.
  `botToken = { source = "env"; provider = "default"; id = "TELEGRAM_BOT_TOKEN"; }`
  works because the gateway wrapper exports `TELEGRAM_BOT_TOKEN` from the file.
- **The `openclaw` CLI must be wrapped to carry `OPENCLAW_GATEWAY_TOKEN`.** The
  gateway wrapper sets that variable only for the gateway process; the CLI reads
  it straight from its own environment and does not resolve SecretRefs at all
  (`GatewaySecretRefUnavailableError`, "… unavailable in this command path"), so
  every `openclaw pairing list|approve`, `channels status`, … fails. The module
  sets `programs.openclaw.package` to a `symlinkJoin` wrapper that exports the
  token, which is also what puts the CLI on the user's PATH.
- **`tg-mtproto-cli` lives in `angeldust-nix-packages`** (`packages/tg-mtproto-cli`)
  and is mapped onto `pkgs.tg-mtproto-cli` by `_lib.nix`. Its `postFixup` renames
  upstream's `bin/tg`, which would collide in `home-manager-path` with the Tangled
  CLI (`github.com/alyraffauf/tg`, installed by
  `modules/development/vcs/tangled.nix`) — the switch fails with `two given
paths contain a conflicting subpath`. Renaming keeps `tg` = Tangled on the
  login PATH and `tg-mtproto` = MTProto everywhere.
- **`pkgs.openclaw` / `pkgs.openclawPackages` come out of `_lib.nix`'s `overlay`.**
  The overlay applies `inputs.nix-openclaw.overlays.default` itself, against a
  private `prev // { nodejs_24 = …; }` (see the Node fix below); there is no
  separate nix-openclaw entry in the overlay list of
  `modules/custom/instantiate/nixos.nix`. `overlay` must not call `prev.extend`:
  `appendOverlays` re-applies the whole overlay list, including ours, which
  recurses.
- **nix-openclaw's Node 24.22.1 fallback is patched in `_lib.nix`'s `overlay`.**
  While nixpkgs ships `nodejs_24` 24.21.0, the input builds the official
  prebuilt `node-v24.22.1-linux-x64` tarball and runs `autoPatchelfHook` over
  it. patchelf 0.19.2 sets the interpreter first and the RPATH second, and that
  second rewrite corrupts the 2 MB-aligned segment of the non-PIE (ET_EXEC)
  binary: the installed `node` then dies with SIGSEGV (exit 139) in
  `installCheckPhase`. The overlay sets `dontAutoPatchelf`, patches the RPATH
  first and the interpreter second, and feeds the result only into the input's
  private package set — `pkgs.nodejs_24` stays nixpkgs', so nothing else
  rebuilds. The version guard makes it inert once nixpkgs ships
  `nodejs_24 >= 24.22.1`.
- **`tg-mtproto-cli` is pinned to `nodejs_22`, not the default `nodejs`.** Node
  24.19.0 backported `node::ObjectWrap` cleanup hooks without the global hook
  registry (nodejs/node#65446), so every NAN-style addon compiled against those
  headers aborts on GC finalization with
  `RemoveEnvironmentCleanupHook: Assertion (env) != nullptr failed`. For this
  package that meant `tg-mtproto auth` dying inside `better-sqlite3` right after
  the phone prompt. Node 22 is unaffected. Revisit when nixpkgs ships a 24.x
  runtime with the full backport.
- **The gateway unit needs an `[Install]` section added by hand.** nix-openclaw
  declares `systemd.user.services.openclaw-gateway` without `Install.WantedBy`,
  so Home Manager writes the unit file but never enables it: `systemctl --user
is-enabled` reports `linked`, there is no `default.target.wants` symlink, and
  the gateway stays `inactive (dead)` until started manually. The module sets
  `Install.WantedBy = [ "default.target" ]` to close that gap.
- **nix-openclaw's bundled plugins do not work under Lix.** Every one of them is
  sourced as `github:openclaw/nix-openclaw-tools?dir=tools/<name>`, and Lix 2.97
  cannot resolve a `?dir=` ref — it builds a relative `path` lock and then
  rejects it with `lock file contains mutable lock '{"path":"../..","type":"path"}'`.
  `goplaces` is the only plugin enabled by default, so the module turns it off
  explicitly; the rest are unusable for the same reason. This is a Lix
  limitation, not a config mistake.
- **The provider must stay on the catalog's OpenAI-compatible route.** OpenClaw
  ships an `opencode-go` provider plugin whose stream wrapper
  (`dist-runtime/stream-*.mjs`) sets both `thinking: enabled` and a scalar
  `reasoning_effort` for `opencode-go/deepseek-v4.1-flash` **without checking
  `api`**. Overriding the route to `api = "anthropic-messages"` +
  `https://opencode.ai/zen/go` therefore sends `reasoning_effort` on the
  Anthropic wire, which zen rejects with HTTP 400 `reasoning_effort: requires a
native Anthropic Messages target` — the agent then fails before replying
  (`Embedded agent failed before reply: LLM request rejected: …`).
  `compat.supportsReasoningEffort = false` does **not** help: it is an
  openai-completions knob, not a wire filter. The module pins
  `api = "openai-completions"` and
  `baseUrl = "https://opencode.ai/inference/go/openai/v1"` (the plugin's own
  catalog route), where `reasoning_effort` is valid and the declared effort
  ladder is `low|high|max`; `thinking` on the Anthropic surface and
  `reasoning_effort` on the OpenAI surface were both verified with curl.

Model provider is **OpenCode Go** (`models.providers.opencode-go`, the
OpenAI-compatible surface at
`https://opencode.ai/inference/go/openai/v1`) reusing the `ai/opencode_api_key`
secret; `defaultModel` in the module picks the model.
Secrets: `openclaw/gateway_token` and `openclaw/telegram_bot_token` (nix-secrets),
materialized under `/run/nix-secrets/secrets/`.

First-run steps that cannot be declarative — the user runs them once:
`tg-mtproto auth` (interactive phone + OTP; credentials land in the system
keychain, sessions in `~/.tg-mtproto-cli/sessions/`) and
`openclaw pairing approve telegram <code>` (admits the first DM).

```bash
systemctl --user status openclaw-gateway
journalctl --user -u openclaw-gateway -f
openclaw channels status --probe
openclaw pairing list telegram
```

## Conventions & gotchas

- alejandra indents with **2 spaces** (alejandra.toml); deadnix runs with
  `--no-underscore` (prefix unused args with `_`) and in edit mode, so it
  **deletes** unused `let` bindings — a new binding and the code using it must
  land in the same edit, otherwise the treefmt hook drops the binding.
- **MCP servers are Nix derivations, not container images**
  (`modules/development/ai/mcp.nix`): `github` is `pkgs.github-mcp-server`,
  `nixos` is `inputs.mcp-nixos.packages.<system>.default`. They used to run
  through podman, which silently froze them — `podman run` reuses a cached tag
  without pulling, so `ghcr.io/utensils/mcp-nixos` sat at 1.0.3 from
  2025-10-18 while upstream shipped 3.x (symptoms: `home_manager_*` dead,
  `nixhub_*` failing with `Expecting value: line 1 column 1` after nixhub.io
  migrated Remix→Next.js). Updates now ride the normal flake path:
  `nix flake update mcp-nixos` or a nixpkgs bump, then `nixos switch`.
  Since mcp-nixos 3.x the server exposes only `nix` (`action` × `source` ×
  `type`) and `nix_versions`; github-mcp-server 1.x consolidates its tools
  too (`issue_read`, `issue_write`, `create_pull_request`, …).
- **`mcp-nixos` must not follow the project nixpkgs.** Upstream declares
  nixpkgs as the floating `channels.nixos.org/nixos-unstable` tarball, and Nix
  re-locks a dependency's inputs instead of honouring its `flake.lock`, so on
  current unstable its `nix/fastmcp4.nix` overlay dies with
  `infinite recursion` (nixpkgs' `mcp-types` inherits from `mcp`, `mcp`
  depends on `mcp-types`). `mcp.nix` therefore pins `flake-file.inputs.
nixpkgs-mcp` to the commit upstream released 3.1.0 against and makes
  `mcp-nixos` follow it; bump the two together. Pinning the nested input's
  URL is not an option — flake-file's nested inputs only accept
  `follows`/`autoFollow`/`inputs`.
- `flake.nix` and `.claude/settings.json` are **generated** (flake-file /
  `files/default.nix`) — never edit them by hand; change the
  `flake-file.inputs` declaration or the `files.file` tree and run
  `write-all`.
- **The `nix-update` override in `modules/parts/_lib.nix` must _append_ to
  `nativeBuildInputs`, not replace it.** `nix-update` is a
  `buildPythonApplication`, so `buildPythonPackage` puts `python`, `wrapPython`
  and the other hooks there and `postFixup` calls `wrapPythonPrograms`.
  Replacing the list drops the hooks and the build dies with
  `wrapPythonPrograms: command not found`.
- **yazi is the upstream flake's package, exposed as `pkgs.yazi` by the
  `fixes` section of `_lib.nix`'s overlay** (`modules/cli/yazi` only declares
  `flake-file.inputs.yazi` and sets `programs.yazi.package = pkgs.yazi`).
  nixpkgs' `cargoUseSystemLibs` hook exports `RUSTONIG_SYSTEM_LIBONIG=1` for
  every Rust build, while upstream's `nix/yazi-unwrapped.nix` passes neither
  `pkg-config` nor `oniguruma`, so `onig_sys` (pulled in by `syntect`'s
  `regex-onig`, new in 26.9) dies with "Unable to find oniguruma in pkg-config".
  The overlay appends both, taken from `inputs.yazi.inputs.nixpkgs` — yazi's
  own nixpkgs — so the binary does not mix two glibcs. Drop the override once
  upstream ships the deps.
- **`nom` is a rom shim, not nix-output-monitor.** `nixos-cli`'s
  `apply.use_nom` hardcodes the `nom` binary (`internal/configuration/flake.go`)
  and passes Nix flags without a `--` separator, while rom only forwards flags
  after `--`; `nix-your-shell` also calls `nom`/`nom-shell` from PATH.
  `pkgs.nom-rom` (`modules/parts/_lib.nix`) provides `bin/nom` — it moves the
  leading installables in front of a `--` it inserts for
  `build|shell|develop`, and otherwise just execs `rom` (so stdin pipe mode
  still works) — and `bin/nom-shell`, a plain `nix-shell` pass-through because
  rom cannot monitor the legacy command. `modules/cli/nix-cli.nix` installs it
  in `environment.systemPackages` (nixos-cli looks `nom` up in PATH, and after
  `reexec_as_root` that is root's system-profile PATH) and points
  `programs.nix-your-shell.nix-output-monitor.package` at it instead of
  `nix-output-monitor`. **Keep `nix-output-monitor.enable = true`** — it is
  what adds the package to `home.packages` and makes the generated
  nushell/fish integration pass `--nom`; setting only `package` leaves the
  wrapper exec'ing plain `nix` (verified with `NIX_YOUR_SHELL_LOG=debug`:
  `Launching nix` and no `--nom`). rom itself is `pkgs.rom`; `earlyoom`
  protects `rom`.
- **nushell's nix completions shadow the nix-your-shell wrapper, so `nix` is
  deliberately absent from `nuCompletionCommands`.** `nu_scripts`'
  `custom-completions/nix/nix-completions.nu` declares multi-word known
  externals (`extern "nix build"`, `"nix develop"`, `"nix shell"`, …), and
  nushell resolves those in preference to the one-word `def --wrapped nix`
  installed by nix-your-shell — so `nix build …` silently ran plain nix while
  `which nix` still reported `custom` (verified: with a stripped `$env.PATH`,
  `nix build` errors with `Command 'nix' not found`, i.e. external dispatch).
  Without the nix completion file the wrapper is used and `nix build` goes
  through `nom` (the rom shim). If you ever re-add `nix` to the list, hide the
  three wrapped subcommands after sourcing the completions:
  `hide "nix build"`, `hide "nix develop"`, `hide "nix shell"` (note: `hide`
  errors on a name that is not defined).
- **oo7 is 0.7.0.beta from `nix-packages`** (`packages/oo7*` in the
  `angeldust-nix-packages` flake). 0.6.0's `Service.Unlock` does not resolve
  alias paths, so `zalando/go-keyring` clients (Tangled's `tg`) fail with
  `failed to unlock correct collection` for
  `/org/freedesktop/secrets/aliases/default`; beta resolves aliases and exposes
  the login collection as `/collection/login`, which go-keyring looks up
  first. `modules/custom/instantiate/nixos.nix` maps `pkgs.oo7`,
  `oo7-server`, `oo7-portal` and `oo7-pam` onto `pkgs.angeldust-pkgs.*`,
  because the nixpkgs `services.oo7` and PAM modules read those attribute
  names directly. **When nixpkgs ships oo7 ≥ 0.7, drop the mapping** (and the
  packages from nix-packages if nothing else uses them).
- `modules/development/ai/opencode/AGENTS.md` is NOT repo docs — it is the
  user's global opencode context file deployed by the opencode module. Don't
  reformat or "clean" it.
- `modules/development/ai/openclaw/workspace/*.md` are the OpenClaw agent's
  workspace bootstrap files (`AGENTS.md`, `SOUL.md`, `TOOLS.md`, `IDENTITY.md`,
  `USER.md`) deployed into `~/.openclaw/workspace`. They are agent context, not
  repo docs — same rule as the opencode `AGENTS.md` above.
- The OMC Claude Code plugin is patched at build time (`omcPlugin` in
  `modules/development/ai/claude/default.nix`): its manifest declares 47
  `./skills/<name>/` paths plus `./commands/`, and Home Manager's symlink farm
  makes all 48 resolve outside the plugin root, so Claude Code drops them as
  "path escapes plugin directory". Both keys are stripped and the components
  load by convention instead. The HUD's rate-limit element is fed by
  `modules/development/ai/claude/_usage-provider.nix` (opencode Go `/v1/usage`),
  because OMC's built-in usage provider only knows Anthropic, z.ai, MiniMax
  and Kimi.
- `ignore/` holds logs/coredumps — irrelevant to config.
- `modules/cli/shells/nushell.nix` patches the `nu-scripts` input at build time
  (`sockets-patched`, used only for `sockets.nu`): the path
  `modules/network/sockets/sockets.nu` **inside the `nu-scripts` input** still
  assumes `str replace` matches by
  regex, while nu 0.116 treats the pattern as a plain substring unless `-r` is
  passed. All five of its replaces are silent no-ops, `detect columns` then
  degrades to a single `data` column and `sockets` dies with
  `nu::shell::column_not_found`. `--replace-fail` makes the patch fail loudly
  if upstream edits those lines.
- The same module patches `custom-completions/gh/gh-completions.nu`
  (`ghCompletions`): its `gh my stars` still calls
  `update cells <closure> <columns>`, but nu 0.116 accepts only a closure and
  takes the column list via `--columns`, so the parse error
  (`nu::parser::extra_positional`) killed the whole completion file at every
  shell start. The patch rewrites that one line with `--replace-fail`, `gh`
  is therefore not in `nuCompletionCommands`, and `extraConfig` sources the
  patched file with a separate `source`. nu_scripts `main` is still broken —
  drop the patch once upstream is fixed.
- Comments in nix files use `# INFO:` / `# WARN:` markers for important notes.

## Adding a New Module

1. Create `modules/<category>/<name>.nix` (flat) declaring
   `angl.<category>.<name> = { nixos = …; homeManager = …; }`. Use a directory
   `modules/<category>/<name>/default.nix` only when the module needs sibling
   files (skills, workspace docs, helper `_*.nix` parts).
2. Needs a new flake input? Declare it right in the module —
   `flake-file.inputs.<name>.url = "github:owner/repo";` — and regenerate with
   `write-all` (or `nix run .#write-flake`).
3. Depends on another aspect (reads its options, needs its secrets)? Declare it
   in the module — `includes = [angl.<category>.<name>];` — instead of listing
   both aspects on the host. The host only lists the entry points.
4. Add the aspect path to the host's `angl.hosts.nixos-pc.includes` list in
   `configurations/nixos-pc/default.nix` (unless another aspect already
   includes it).
5. import-tree handles discovery automatically — no other wiring needed.

**Gotcha:** a module that references a brand-new input in its _body_ is fine, but
do not reference one from `modules/parts/_lib.nix` or any expression that flake
evaluation forces (`perSystem.pkgs`, the overlay): `write-flake` has to evaluate
the flake to regenerate `flake.nix`, so it deadlocks on an input that is not in
`flake.nix` yet. New inputs are evaluated lazily at host instantiation
(`modules/custom/instantiate/nixos.nix`) for exactly this reason.

**Gotcha:** a brand-new file is invisible to `nix eval` / `nixos dry-build` until
it is in the git index. In this jj-colocated repo, snapshot the working copy
first (any `jj` command does it) or `write-all` will not see the new module.

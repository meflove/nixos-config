{inputs, ...}: {
  imports = [
    inputs.devenv.flakeModule
  ];

  flake-file.inputs = {
    devenv.url = "github:cachix/devenv";
    devenv-root = {
      url = "file+file:///dev/null";
      flake = false;
    };
    nix-direnv.url = "github:nix-community/nix-direnv";
    mk-shell-bin.url = "github:rrbutani/nix-mk-shell-bin";
    git-hooks.url = "github:cachix/git-hooks.nix";
    git-hooks-nix.url = "github:cachix/git-hooks.nix";
    statix.url = "github:molybdenumsoftware/statix";
    nix2container.url = "github:nlewo/nix2container";
    flake-compat.url = "github:NixOS/flake-compat";
  };

  angl.flake-parts.default = {
    files = _: {
      file.".envrc" = {
        text =
          # bash
          ''
            #!/usr/bin/env bash

            source "${inputs.nix-direnv.outPath}/direnvrc"

            export DEVENV_IN_DIRENV_SHELL=true

            watch_file flake.nix
            watch_file flake.lock
            watch_file shells/default.nix

            mkdir -p "$PWD/.devenv"
            DEVENV_ROOT_FILE="$PWD/.devenv/root"
            printf %s "$PWD" >"$DEVENV_ROOT_FILE"
            if ! use flake . --override-input devenv-root "file+file://$DEVENV_ROOT_FILE"; then
              echo "devenv could not be built. The devenv environment was not loaded. Make the necessary changes to devenv.nix and hit enter to try again." >&2
            fi
          '';
      };
    };
  };

  perSystem = {
    config,
    lib,
    pkgs,
    ...
  }: {
    devenv.shells.default = {
      name = "nixland";
      env.REPO_HOST = "github";

      packages = let
        write-all =
          pkgs.writeShellScriptBin "write-all"
          # bash
          ''
            nix run .#write-flake
            nix run .#write-files
            nix fmt
          '';
      in
        lib.attrValues
        {
          inherit
            (pkgs)
            glow # for md files
            sops # secret management

            # enterShell deps
            ncurses
            ;
          inherit
            write-all # flake-files and files inputs writer
            ;
        };

      enterShell =
        # bash
        ''
          printf "\n\n%s⚙  Welcome%s to the %s NixOS %sconfiguration development %sshell!\n" \
            "$(tput setaf 3)" \
            "$(tput sgr0)" \
            "$(tput setaf 6)" \
            "$(tput setaf 5)" \
            "$(tput setaf 2)"

          timestamp=${toString inputs.nixpkgs.sourceInfo.lastModified}
          rev=${toString inputs.nixpkgs.sourceInfo.shortRev}
          url=https://github.com/NixOS/nixpkgs/tree/$rev
          date_str=$(date -d "@$timestamp" +"%d.%m.%Y")

          printf "%s%s %sNixpkgs pinned in the flake.lock:%s %s\e]8;;$url\a$rev\e]8;;\a%s ($date_str)\n\n" \
            "$(tput setaf 6 bold)" \
            "$(tput sgr0)" \
            "$(tput setaf 3)" \
            "$(tput sgr 0)" \
            "$(tput setaf 6 bold)"\
            "$(tput sgr0)"

          ${lib.getExe pkgs.jujutsu} status --no-pager
        '';

      git-hooks = {
        package = pkgs.prek;
        default_stages = ["pre-commit" "pre-push"];

        hooks = {
          treefmt = {
            enable = true;
            package = config.treefmt.build.wrapper;
          };

          # Basic hooks
          shellcheck = {
            enable = true;
            excludes = ["^\\.envrc$"];
          };
          end-of-file-fixer.enable = true;
          detect-private-keys.enable = true;
        };
      };
    };
  };
}

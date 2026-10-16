let
  baseFollowInputs = [
    "flake-compat"
    "flake-parts"
    "flake-utils"
    "git-hooks"
    "git-hooks-nix"
    "import-tree"
    "pkgs-by-name"
    "pkgs-by-name-for-flake-parts"
    "treefmt-nix"
    "wrappers"
    "nix-wrapper-modules"
  ];
in rec {
  mkNativeInputs = extra: lockedInputs: let
    excluded = baseFollowInputs ++ extra;
    native = name: input:
      if builtins.elem name excluded
      then {}
      else {
        autoFollow = false;
        inputs = builtins.mapAttrs native (input.inputs or {});
      };
  in
    builtins.mapAttrs native lockedInputs;

  mkPkgs = {
    config ? {},
    inputs,
    system,
  }: let
    branch-config = {
      inherit system;

      config =
        {
          allowBroken = true;
          allowInsecure = true;
          allowUnfree = true;
          cudaSupport = true;
        }
        // config;
    };

    nixpkgs = inputs.nixpkgs-patcher.lib.patchNixpkgs {
      inherit inputs system;
      inherit (inputs) nixpkgs;
      enableTroubleshootingShell = false;
    };
  in
    import nixpkgs (branch-config
      // {
        overlays = [
          inputs.niri.overlays.niri
          inputs.hyprland.overlays.default
          inputs.nix-cachyos-kernel.overlays.default
          inputs.angeldust-nix-packages.overlays.default
          inputs.atuin.overlays.default
          (import "${inputs.statix}/overlay.nix")
          (final: prev: overlay branch-config inputs final prev)
        ];
      });

  overlay = branch-config: inputs: final: prev: let
    inherit (prev.stdenv.hostPlatform) system;

    openclawPkgs = inputs.nix-openclaw.overlays.default final (prev
      // {
        inherit nodejs_24;
      });

    nodejs_24 =
      if prev.lib.versionAtLeast prev.nodejs_24.version "24.22.1"
      then prev.nodejs_24
      else
        (prev.callPackage "${inputs.nix-openclaw}/nix/packages/nodejs-24.nix" {
          inherit (prev) nodejs_24;
        }).overrideAttrs (old: {
          dontAutoPatchelf = true;
          nativeBuildInputs = (old.nativeBuildInputs or []) ++ [prev.patchelf];
          postInstall =
            (old.postInstall or "")
            + ''
              patchelf --set-rpath ${prev.lib.makeLibraryPath [prev.stdenv.cc.cc.lib]} "$out/bin/node"
              patchelf --set-interpreter ${prev.stdenv.cc.bintools.dynamicLinker} "$out/bin/node"
            '';
        });
  in
    openclawPkgs
    // {
      # pkgSets
      unstable = import inputs.nixpkgs branch-config;
      master = import inputs.nixpkgs-master branch-config;
      jonhermansen-nur-pkgs = inputs.jonhermansen-nur-packages.legacyPackages.${system};
      llm-agents = inputs.llm-agents.packages.${system};
      nix-gaming = inputs.nix-gaming.packages.${system};
      nur = import inputs.nur {
        nurpkgs = final.unstable;
        pkgs = final.unstable;
      };
      firefox-addons = final.nur.repos.rycee.firefox-addons;

      # pkgs
      ayugram-desktop = inputs.ayugram-desktop.packages.${system}.ayugram-desktop;
      freesmlauncher = inputs.freesmlauncher.packages.${system}.freesmlauncher.override {
        gamemodeSupport = true;
        controllerSupport = true;
        textToSpeechSupport = false;
      };
      iloader = inputs.iloader.packages.${system}.iloader;
      iris = inputs.iris.packages.${system}.iris;

      gamescope = final.gamescope_git;
      gamescope-wsi = final.gamescope-wsi_git;
      gamescope-wsi32 = final.gamescope-wsi32_git;
      mangohud = final.mangohud_git;

      tg-mtproto-cli = final.angeldust-pkgs.tg-mtproto-cli;

      oo7 = final.angeldust-pkgs.oo7;
      oo7-server = final.angeldust-pkgs.oo7-server;
      oo7-portal = final.angeldust-pkgs.oo7-portal;
      oo7-pam = final.angeldust-pkgs.oo7-pam;

      # fixes
      viddy = final.master.viddy;

      zellij =
        inputs.zellij.packages.${system}.zellij.overrideAttrs
        (old: {
          buildInputs = old.buildInputs ++ [final.sqlite];
          doCheck = false;
        });

      yazi = let
        yaziPkgs = inputs.yazi.packages.${system};
        yaziNixpkgs = inputs.yazi.inputs.nixpkgs.legacyPackages.${system};
        yazi-unwrapped =
          yaziPkgs.yazi-unwrapped.overrideAttrs
          (old: {
            nativeBuildInputs = old.nativeBuildInputs ++ [yaziNixpkgs.pkg-config];
            buildInputs = old.buildInputs ++ [yaziNixpkgs.oniguruma];
          });
      in
        yaziPkgs.default.override {inherit yazi-unwrapped;};

      nix = final.lix;
      nixos-cli = inputs.nixos-cli.packages.${system}.nixos-cli.override {nix = final.lix;};

      # INFO: nixos-cli's `apply.use_nom` hardcodes the `nom` binary and passes
      # Nix flags without `--`, while rom only forwards them after `--`;
      # nix-your-shell also calls `nom`/`nom-shell` from PATH. Both callers get
      # rom through these shims.
      nom-rom = prev.symlinkJoin {
        name = "nom-rom";

        paths = [
          (prev.writeShellApplication {
            name = "nom";
            runtimeInputs = [final.nix final.rom];

            text = ''
              # rom parses its own flags, so Nix flags must come after `--`.
              case ''${1-} in
                build | shell | develop) ;;
                *) exec rom "$@" ;;
              esac

              sub=$1
              shift

              installables=()
              while [ $# -gt 0 ] && [[ $1 != -* ]]; do
                installables+=("$1")
                shift
              done

              # Fold a separator the caller may have supplied into our own.
              if [ $# -gt 0 ] && [ "$1" = -- ]; then
                shift
              fi

              if [ $# -gt 0 ]; then
                set -- -- "$@"
              fi

              exec rom "$sub" "''${installables[@]}" "$@"
            '';
          })

          (prev.writeShellApplication {
            name = "nom-shell";
            runtimeInputs = [final.nix];

            # rom cannot monitor the legacy `nix-shell`, so pass through.
            text = ''
              exec nix-shell "$@"
            '';
          })
        ];
      };
      nix-update =
        inputs.nix-update.packages.${system}.nix-update.overrideAttrs
        (_finalAttrs: previousAttrs: {
          nativeBuildInputs =
            previousAttrs.nativeBuildInputs
            ++ prev.lib.attrValues {
              inherit
                (final)
                lix
                nix-prefetch-git
                ;
              inherit
                (final.yarn-berry)
                yarn-berry-fetcher
                ;
            };
          makeWrapperArgs = [
            "--prefix"
            "PATH"
            ":"
            (
              prev.lib.makeBinPath
              (
                prev.lib.attrValues {
                  inherit
                    (final)
                    lix
                    nixpkgs-review
                    nix-prefetch-git
                    ;
                  inherit
                    (final.yarn-berry)
                    yarn-berry-fetcher
                    ;
                }
              )
            )
          ];
        });

      fastfetch = prev.fastfetch.override {
        zfsSupport = true;
      };
    };
}

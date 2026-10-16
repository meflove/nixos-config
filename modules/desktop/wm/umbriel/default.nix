{angl, ...}: {
  flake-file.inputs = {
    umbriel.url = "github:noctalia-dev/umbriel";
    umbriel-shaders = {
      url = "github:noctalia-dev/community-umbriel-shaders";
      flake = false;
    };
  };

  angl.desktop.wm.umbriel = {
    includes = [
      angl.desktop.wm.noctalia
      angl.desktop.wm.wayland
      angl.desktop.zen-browser
      angl.desktop.xdg
    ];

    nixos = {
      lib,
      host,
      inputs,
      ...
    }: {
      imports = [inputs.umbriel.nixosModules.default];

      environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-umbriel.json".text =
        lib.toJSON
        {
          rules = [
            {
              pattern = {
                feature = "procname";
                matches = "umbriel";
              };
              profile = "Limit Free Buffer Pool On Wayland Compositors";
            }
          ];
          profiles = [
            {
              name = "Limit Free Buffer Pool On Wayland Compositors";
              settings = [
                {
                  key = "GLVidHeapReuseRatio";
                  value = 0;
                }
              ];
            }
          ];
        };

      programs.umbriel = {
        enable = true;
        package = inputs.umbriel.packages.${host.system}.default;
        portalPackage = inputs.umbriel.packages.${host.system}.xdg-desktop-portal-umbriel;
      };

      security.polkit.enable = true;
    };

    homeManager = {
      config,
      lib,
      pkgs,
      host,
      inputs,
      osConfig,
      ...
    }: let
      settings = import ./_settings.nix {
        inherit
          config
          lib
          host
          inputs
          pkgs
          ;
      };

      binds = import ./_binds.nix {
        inherit
          config
          lib
          pkgs
          host
          inputs
          osConfig
          ;
      };

      umbriel = lib.getExe config.programs.umbriel.package;

      configDir = "${config.xdg.configHome}/umbriel";
      normalConfig = "${configDir}/config.toml";
      gamemodeConfig = "${configDir}/gamemode.toml";

      withToggle = target: cfg:
        cfg
        // {
          keybinds =
            binds
            // {
              "Mod+F1" = {
                action = "spawn ${umbriel} config-replace ${target}";
                repeat = false;
              };
            };
        };

      gamemode = import ./_gamemode.nix {
        inherit lib;
        base = settings;
      };
    in {
      imports = [inputs.umbriel.homeModules.default];

      programs.umbriel = {
        inherit (osConfig.programs.umbriel) enable package;
        settings = withToggle gamemodeConfig settings;
      };

      xdg.configFile."umbriel/gamemode.toml".source =
        (pkgs.formats.toml {}).generate "umbriel-gamemode.toml" (withToggle normalConfig gamemode);
    };
  };
}

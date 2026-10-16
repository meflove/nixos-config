{angl, ...}: {
  flake-file.inputs = {
    niri.url = "github:epireyn/niri-flake";
  };

  angl.desktop.wm.niri = {
    includes = [
      angl.desktop.wm.session
      angl.desktop.wm.wayland
      angl.desktop.wm.notifications.dunst
      angl.desktop.wm.waybar
      angl.desktop.wm.vicinae
      angl.desktop.wm.hyprlock
      angl.desktop.zen-browser
      angl.desktop.xdg

      angl.cli.otter-launcher
      angl.cli.clipse
    ];

    nixos = {
      lib,
      pkgs,
      ...
    }: {
      environment = {
        etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text =
          lib.toJSON
          {
            rules = [
              {
                pattern = {
                  feature = "procname";
                  matches = "niri";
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
      };

      programs = {
        niri = {
          enable = true;
          package = pkgs.niri-unstable;
          useNautilus = true;
        };
      };

      security = {
        polkit.enable = true;
      };

      xdg.portal.config.niri."org.freedesktop.impl.portal.Secret" = lib.mkForce "oo7-portal;gnome-keyring;";
    };

    homeManager = {
      config,
      lib,
      pkgs,
      host,
      inputs,
      osConfig,
      ...
    }: {
      imports = [inputs.niri.homeModules.niri];

      programs.niri = let
        settings = import ./_settings.nix {
          inherit osConfig host;
          inherit pkgs lib config inputs;
        };
      in {
        inherit (osConfig.programs.niri) package enable;

        inherit settings;
      };
    };
  };
}

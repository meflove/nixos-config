{angl, ...}: {
  flake-file.inputs = {
    hyprland.url = "github:hyprwm/Hyprland";
  };

  angl.desktop.wm.hyprland = {
    includes = [
      angl.desktop.wm.session
      angl.desktop.wm.wayland
      angl.desktop.wm.hyprlock
      angl.desktop.zen-browser
      angl.desktop.xdg

      angl.cli.clipse
      angl.cli.otter-launcher
    ];

    nixos = {
      host,
      inputs,
      ...
    }: {
      imports = [inputs.hyprland.nixosModules.default];

      programs = {
        dconf.enable = true;

        xwayland.enable = true;
        hyprland = {
          enable = true;
          package = inputs.hyprland.packages.${host.system}.hyprland;
          portalPackage = inputs.hyprland.packages.${host.system}.xdg-desktop-portal-hyprland;
        };
      };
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
      settings = import ./_settings.nix {inherit config lib host;};
      rules = import ./_rules.nix;
      binds = import ./_binds.nix {inherit config lib pkgs inputs osConfig host;};
    in {
      imports = [inputs.hyprland.homeManagerModules.default];

      wayland.windowManager.hyprland = {
        inherit (osConfig.programs.hyprland) enable package portalPackage;

        systemd = {
          enable = true;

          variables = [
            "--all"
            "DISPLAY"
            "WAYLAND_DISPLAY"
            "XDG_CURRENT_DESKTOP"
          ];

          enableXdgAutostart = true;
        };

        xwayland.enable = true;

        settings =
          settings
          // {
            exec-once = [
              "systemctl --user start hyprland-session.target"
              "systemctl --user start hyprpolkitagent"

              "[workspace 1 silent] ${lib.getExe inputs.ayugram-desktop.packages.${host.system}.default}"
              "[workspace 2 silent] ${lib.getExe config.programs.zen-browser.package}"
              # "[workspace special silent] ${lib.getExe pkgs.angeldust-pkgs.soundcloud-desktop}"
            ];

            bind = binds;
            bindm = [
              "Super, mouse:272, movewindow"
              "Super, mouse:273, resizewindow"
            ];

            windowrule = rules.windowRules;
            layerrule = rules.layerRules;
          };
      };

      home = {
        packages = lib.attrValues {
          inherit
            (pkgs)
            libnotify
            hyppolkitagent
            ;
        };

        sessionVariables = {
          QT_QPA_PLATFORM = "wayland";
          WLR_NO_HARDWARE_CURSORS = "1";

          XDG_SESSION_TYPE = "wayland";
          WLR_RENDERER = "vulkan";
          ELECTRON_OZONE_PLATFORM_HINT = "wayland";
          NIXOS_OZONE_WL = "1";
        };
      };
    };
  };
}

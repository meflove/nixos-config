{
  angl.desktop.wm.wayland = {
    nixos = {
      lib,
      pkgs,
      ...
    }: {
      environment = {
        sessionVariables = {
          QT_QPA_PLATFORM = "wayland";
          WLR_NO_HARDWARE_CURSORS = "1";

          XDG_SESSION_TYPE = "wayland";
          WLR_RENDERER = "vulkan";
          ELECTRON_OZONE_PLATFORM_HINT = "wayland";
          NIXOS_OZONE_WL = "1";
        };
        systemPackages = lib.attrValues {
          inherit
            (pkgs)
            wl-clipboard
            ;
        };
      };

      programs = {
        xwayland.enable = true;
      };
    };
  };
}

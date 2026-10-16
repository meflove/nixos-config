{angl, ...}: {
  angl.desktop.wm.waybar = {
    includes = [angl.desktop.xdg];

    homeManager = {
      config,
      lib,
      pkgs,
      osConfig,
      ...
    }: {
      programs.waybar = {
        enable = true;
        systemd.enable = true;

        style = import ./_style.nix {
          inherit config;
        };

        settings = import ./_settings.nix {
          inherit osConfig;
          inherit pkgs lib config;
        };
      };

      # Add required packages for waybar modules
      home.packages = lib.attrValues {
        inherit
          (pkgs)
          playerctl # For MPRIS module
          waybar-mpris
          ;
      };
    };
  };
}

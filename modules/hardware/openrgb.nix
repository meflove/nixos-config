_: {
  angl.hardware.openrgb = {
    nixos = {pkgs, ...}: {
      services.hardware = {
        openrgb = {
          enable = true;
          package = pkgs.openrgb-with-all-plugins;
          motherboard = "intel";
        };
      };
    };
  };
}

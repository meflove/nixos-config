_: {
  flake-file.inputs = {
    nix-flatpak.url = "github:gmodena/nix-flatpak";
  };

  angl.desktop.flatpak = {
    nixos = {inputs, ...}: {
      imports = [inputs.nix-flatpak.nixosModules.nix-flatpak];

      services.flatpak = {
        enable = true;
        update.auto.enable = true;

        packages = [
          "org.vinegarhq.Sober"
        ];
      };
      xdg.portal.enable = true;
    };
  };
}

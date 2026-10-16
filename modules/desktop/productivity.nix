_: {
  flake-file.inputs = {
    nix-craftapps.url = "github:olafkfreund/nix-craftapps";
  };

  angl.desktop.productivity = {
    nixos = {inputs, ...}: {
      imports = [inputs.nix-craftapps.nixosModules.default];

      programs.craftapps = {
        enable = true;
        linkFonts = true;
      };
    };

    homeManager = {
      lib,
      pkgs,
      inputs,
      ...
    }: {
      imports = [inputs.nix-craftapps.homeManagerModules.default];

      programs.craftapps = {
        enable = true;
        mcp.enable = true;

        apps =
          lib.genAttrs [
            "wordcraft"
            "deckcraft"
            "gridcraft"
            "pdfcraft"
            "cadcraft"
            "photocraft"
            "filmcraft"
          ] (_: {
            enable = true;
          });
      };

      home.packages = let
        obsidian = inputs.wrappers.lib.wrapPackage (_: {
          inherit pkgs;
          package = pkgs.obsidian;
          flags = {
            "--enable-features" = "UseOzonePlatform,VaapiVideoDecodeLinuxGL,WaylandWindowDecorations";
            "--ozone-platform" = "wayland";
          };
          flagSeparator = "=";
        });
      in
        lib.attrValues {
          inherit
            (pkgs)
            # for libreoffice
            corefonts
            vista-fonts
            rustdesk
            ;
          inherit
            obsidian
            ;
        };
    };
  };
}

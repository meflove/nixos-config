{self, ...}: {
  flake-file.inputs = {
    ayugram-desktop = {
      url = "github:ndfined-crp/ayugram-desktop";
      inputs = (import ../../parts/_lib.nix).mkNativeInputs [] self.inputs.ayugram-desktop.inputs;
    };
  };

  angl.desktop.communication = {
    homeManager = {
      lib,
      pkgs,
      ...
    }: {
      home.packages = lib.attrValues {
        inherit
          (pkgs)
          # session-desktop
          ayugram-desktop
          ;
      };
    };
  };
}

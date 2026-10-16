_: {
  flake-file.inputs = {
    lanzaboote.url = "github:nix-community/lanzaboote";
    ## Fix build for lanzaboote
    rust-overlay.url = "github:oxalica/rust-overlay";
  };

  angl.boot.secureboot = {
    nixos = {
      lib,
      pkgs,
      inputs,
      ...
    }: {
      imports = [inputs.lanzaboote.nixosModules.lanzaboote];

      boot = {
        lanzaboote = {
          enable = true;
          pkiBundle = "/var/lib/sbctl";
          autoGenerateKeys.enable = true;
          autoEnrollKeys = {
            enable = true;
            autoReboot = true;
          };
        };

        loader = {
          systemd-boot.enable = lib.mkForce false;
          efi = {
            efiSysMountPoint = "/efi";
            canTouchEfiVariables = true;
          };
        };
      };

      environment.systemPackages = lib.attrValues {
        inherit
          (pkgs)
          sbctl
          ;
      };
    };
  };
}

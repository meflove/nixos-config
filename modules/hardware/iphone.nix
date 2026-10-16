_: {
  flake-file.inputs = {
    iloader.url = "github:nab138/iloader";
  };

  angl.hardware.iphone = {
    nixos = {
      lib,
      pkgs,
      user,
      ...
    }: {
      services = {
        usbmuxd = {
          enable = true;
          package = pkgs.usbmuxd2;
        };
        airpods-helper = {
          enable = true;
          user = user.userName;
        };
      };
      programs.librepods.enable = true;

      environment.systemPackages = lib.attrValues {
        inherit
          (pkgs)
          libimobiledevice
          idevicerestore
          ifuse # optional, to mount using 'ifuse'
          # iloader
          ;
      };
    };

    homeManager = {pkgs, ...}: {
      programs.blueferry = {
        enable = true;
        package = pkgs.angeldust-pkgs.blueferry-quickshell;
      };
    };
  };
}

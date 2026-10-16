_: {
  angl.desktop.icloud-keychain = {
    nixos = _: {
      services.icloud-keychain = {
        enable = true;
      };
    };

    homeManager = {lib, ...}: {
      programs.zen-browser = {
        profiles = {
          "angeldust" = {
            settings = lib.flattenAttrsDot {
              # for icloud extension https://github.com/Sank6/iCloud-Keychain-for-Linux
              xpinstall.signatures.required = false;
            };
          };
        };
      };
    };
  };
}

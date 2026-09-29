{
  flake = _: {
    nixosModules.${baseNameOf ./.} = {lib, ...}: {
      services.icloud-keychain = {
        enable = true;
      };
      hm = {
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
  };
}

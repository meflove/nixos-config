_: {
  angl.core.users = {
    nixos = {
      config,
      lib,
      pkgs,
      host,
      user,
      ...
    }: {
      sops = {
        secrets = lib.flattenSecrets {
          pass = {
            neededForUsers = true;
          };
        };
      };
      nix-secrets = {
        secrets = lib.flattenSecrets {
          pass.neededForUsers = true;
        };
      };

      services = {
        getty = {
          autologinUser = user.userName;
          autologinOnce = true;
        };
        userborn.enable = true;
      };

      users = {
        defaultUserShell =
          if config.programs.fish.enable
          then config.programs.fish.package
          else pkgs.bash;

        groups = {
          ${user.userName} = {};
          media = {};
        };

        users = {
          ${user.userName} = {
            hashedPasswordFile = config.security.nix-secrets.secrets.pass.path;

            shell =
              if config.programs.fish.enable
              then config.programs.fish.package
              else pkgs.bash;

            home = "/home/" + user.userName;
            createHome = true;

            openssh.authorizedKeys.keys = import ./_ssh-keys.nix;

            extraGroups = [
              "input"
              "video"
              "users"

              "wheel"
            ];

            description = "nixos system user, owner of ${host.hostName}!";
          };

          root = {
            initialHashedPassword = lib.mkForce null;
          };

          media = {
            isSystemUser = true;
            group = "media";
          };
        };
      };
    };
  };
}

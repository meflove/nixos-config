_: {
  angl.core.security = {
    nixos = {
      config,
      lib,
      user,
      ...
    }: {
      nix-secrets = {
        secrets = lib.flattenSecrets {
          oo7.keyring_password = {
            owner = user.userName;
            mode = "0400";
          };
        };
      };
      sops = {
        secrets = lib.flattenSecrets {
          oo7.keyring_password = {
            owner = user.userName;
            mode = "0400";
          };
        };
      };

      users.users = {
        ${user.userName} = {
          extraGroups = [
            "wheel"
          ];
        };
      };

      services = {
        oo7.enable = true;
        gnome.gnome-keyring.enable = lib.mkForce false;
      };
      systemd.user.services.oo7-daemon.serviceConfig.LoadCredential = "oo7.keyring-encryption-password:${config.nix-secrets.secrets."oo7/keyring_password".path}";

      security = {
        sudo.enable = false;

        sudo-rs = {
          enable = true;
          execWheelOnly = true;
          wheelNeedsPassword = true;

          extraRules = let
            swBin = "/run/current-system/sw/bin";
            wrappersBin = "/run/wrappers/bin";
          in [
            {
              groups = ["wheel"];
              commands = [
                # We're using the name of the symlink in the final system image instead of, for
                # example `"${pkgs.systemd}/bin/shutdown"`, because in the final system it is the symlink
                # that will be invoked and sudo matches against the invoked command and not the resolved
                # binary
                {
                  command = "${swBin}/btrbk";
                  options = ["NOPASSWD"];
                }
                {
                  command = "${swBin}/nixos";
                  options = ["NOPASSWD"];
                }
                {
                  command = "${swBin}/shutdown";
                  options = ["NOPASSWD"];
                }
                {
                  command = "${swBin}/reboot";
                  options = ["NOPASSWD"];
                }
                {
                  command = "${swBin}/poweroff";
                  options = ["NOPASSWD"];
                }
                {
                  command = "${wrappersBin}/mount";
                  options = ["NOPASSWD"];
                }
                {
                  command = "${wrappersBin}/umount";
                  options = ["NOPASSWD"];
                }
              ];
            }
          ];
        };
      };
    };

    homeManager = {lib, ...}: {
      services.gnome-keyring.enable = lib.mkForce false;
    };
  };
}

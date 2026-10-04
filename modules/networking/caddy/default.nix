{
  flake = _: {
    nixosModules.${baseNameOf ./.} = {
      config,
      lib,
      ...
    }: {
      sops.secrets = lib.flattenSecrets {
        caddy.ca_root_key = {
          owner = "caddy";
          mode = "0400";
        };
      };
      nix-secrets.secrets = lib.flattenSecrets {
        caddy.ca_root_key = {
          owner = "caddy";
          mode = "0400";
        };
      };

      security.pki.certificateFiles = [./ca/root.crt];

      services.caddy = {
        enable = true;

        virtualHosts = {
          "http://ca.home.arpa".extraConfig = ''
            root * ${./ca}
            file_server
          '';
        };

        globalConfig =
          # caddy
          ''
            local_certs

            skip_install_trust

            pki {
              ca local {
                root {
                  format pem_file
                  cert ${./ca/root.crt}
                  key ${config.nix-secrets.secrets."caddy/ca_root_key".path}
                }
              }
            }
          '';
      };
    };
  };
}

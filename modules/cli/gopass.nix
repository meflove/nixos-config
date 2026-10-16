_: {
  angl.cli.gopass = {
    nixos = {
      config,
      lib,
      ...
    }: {
      sops = {
        secrets = lib.flattenSecrets {
          pass = {
            mode = "0444";
          };
        };
      };
      environment = {
        extraInit = ''
          if [ -f ${config.nix-secrets.secrets.pass.path} ]; then
            export GOPASS_AGE_PASSWORD=$(cat ${config.nix-secrets.secrets.pass.path})
          fi
        '';
      };
    };

    homeManager = {
      config,
      pkgs,
      ...
    }: {
      home.packages = [pkgs.gopass];

      programs = {
        zen-browser = {
          nativeMessagingHosts = [pkgs.gopass-jsonapi];
        };
        password-store = {
          enable = true;
          package = pkgs.gopass;
          settings = {
            PASSWORD_STORE_DIR = "${config.xdg.dataHome}/gopass/stores/root";
            PASSWORD_STORE_KEY = "";
          };
        };
      };
    };
  };
}

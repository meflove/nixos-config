{
  flake-file.inputs = {
    proxy-suite-flake.url = "github:fufsob/proxy-suite-flake";
    zapret-discord-youtube.url = "github:kartavkun/zapret-discord-youtube";
  };

  angl.networking.zapret = {
    nixos = {
      config,
      inputs,
      ...
    }: {
      imports = [inputs.proxy-suite-flake.nixosModules.default];

      sops = {
        secrets = {
          tg_ws_proxy = {};
        };
      };
      nix-secrets = {
        secrets = {
          tg_ws_proxy = {};
        };
      };
      services.proxy-suite = {
        enable = true;

        proxy.enable = false;

        tgWsProxy = {
          # INFO:
          # connect via this link
          # https://t.me/proxy?server=127.0.0.1&port=1443&secret=dda95d4572bdc10eebaa57192dd9384095
          enable = true;
          listener = {
            address = "127.0.0.1";
            port = 1443;
          };
          secretFile = config.nix-secrets.secrets.tg_ws_proxy.path;
        };

        zapret = let
          excludeDomains = [
            "chat.z.ai"
            "z.ai"
            "api.z.ai"

            "jj-vcs.dev"
            "docs.jj-vcs.dev"

            "carapace.sh"

            "fandom.com"

            "nushell.sh"

            "cdn.fwupd.org"

            "dl.winehq.org"

            "static.crates.io"
            "crates.io"
            "static.rust-lang.org"

            "zellij.dev"

            "lazyvim.org"

            "nix.dev"
            "cachix.org"
            "nixos-cache-proxy.cofob.dev"
            "nixos.org"
            "cache.nixos.org"
            "releases.nixos.org"
            "cache.nixos.org"
            "channels.nixos.org"
            "search.nixos.org"
            "cache.garnix.io"
            "garnix-cache.com"
            "cache.nixos-cuda.org"
            "git.lix.systems"
            "m1.ppy.sh"
            "snix.dev"
            "dl.genymotion.com"
            "chaotic.cx"
          ];
        in {
          enable = true;
          engine = "zapret2";

          zapret2 = {
            inherit excludeDomains;
            strategySource = "z2k";
          };

          zapret-discord-youtube = {
            inherit excludeDomains;
            # configName = "general (ALT12)";
            gameFilter = "all";
          };
        };
      };
    };
  };
}

{lib, ...}: let
  nixosOrgKey = "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=";

  caches = [
    {
      url = "https://mirror.yandex.ru/nixos";
      public_key = nixosOrgKey;
      priority = 10;
    }
    {
      url = "https://cache.nixos.org";
      public_key = nixosOrgKey;
    }
    {
      url = "https://aseipp-nix-cache.freetls.fastly.net";
      priority = 20;
    }
    {
      url = "https://nix-gaming.cachix.org";
      public_key = "nix-gaming.cachix.org-1:nbjlureqMbRAxR1gJ/f3hxemL9svXaZF/Ees8vCUUs4=";
    }
    {
      url = "https://chaotic-nyx.cachix.org";
      public_key = "chaotic-nyx.cachix.org-1:HfnXSw4pj95iI/n17rIDy40agHj12WfF+Gqk6SonIT8=";
    }
    {
      url = "https://nix-community.cachix.org";
      public_key = "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs=";
    }
    {
      url = "https://hyprland.cachix.org";
      public_key = "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=";
    }
    {
      url = "https://umbriel.cachix.org";
      public_key = "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw=";
    }
    {
      url = "https://yazi.cachix.org";
      public_key = "yazi.cachix.org-1:Dcdz63NZKfvUCbDGngQDAZq6kOroIrFoyO064uvLh8k=";
    }
    {
      url = "https://devenv.cachix.org";
      public_key = "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw=";
    }
    {
      url = "https://nvim-treesitter-main.cachix.org";
      public_key = "nvim-treesitter-main.cachix.org-1:cbwE6blfW5+BkXXyeAXoVSu1gliqPLHo2m98E4hWfZQ=";
    }
    {
      url = "https://niri.cachix.org";
      public_key = "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964=";
    }
    {
      url = "https://watersucks.cachix.org";
      public_key = "watersucks.cachix.org-1:6gadPC5R8iLWQ3EUtfu3GFrVY7X6I4Fwz/ihW25Jbv8=";
    }
    {
      url = "https://claude-code.cachix.org";
      public_key = "claude-code.cachix.org-1:YeXf2aNu7UTX8Vwrze0za1WEDS+4DuI2kVeWEE4fsRk=";
    }
    {
      url = "https://meflove.cachix.org";
      public_key = "meflove.cachix.org-1:daXeLaZBNNJOngNUDEoylRfvtai2uSFOqdg29fN+7N8=";
    }
    {
      url = "https://nixpkgs-unfree.cachix.org";
      public_key = "nixpkgs-unfree.cachix.org-1:hqvoInulhbV4nJ9yJOEr+4wxhDV4xq2d1DK7S6Nj6rs=";
    }
    {
      url = "https://ayugram-desktop.cachix.org";
      public_key = "ayugram-desktop.cachix.org-1:AZ5EqHrJsAKL5YkZYLPEsb1FdD9QlypUwQ0REcJftgA=";
    }
    {
      url = "https://nix-secrets.cachix.org";
      public_key = "nix-secrets.cachix.org-1:NSwybk1LexO4kPH755itLM1t2NGegVq9YR22KlG8Vp0=";
    }
    {
      url = "https://cache.xinux.uz";
      public_key = "cache.xinux.uz:BXCrtqejFjWzWEB9YuGB7X2MV4ttBur1N8BkwQRdH+0=";
    }
    {
      url = "https://cache.nixos-cuda.org";
      public_key = "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=";
      priority = 70;
      # INFO: this cache wins the latency race but has poor throughput;
      # let it serve only paths that exist nowhere else
      filters = [
        {
          action = "allow";
          field = "name";
          pattern = "cuda*";
        }
        {
          action = "allow";
          field = "name";
          pattern = "onnxruntime*";
        }
        {
          action = "allow";
          field = "name";
          pattern = "openvino*";
        }
      ];
    }
    {
      url = "https://cache.flox.dev";
      public_key = "flox-cache-public-1:7F4OyH7ZCnFhcze3fJdfyXYLQw/aV7GEed86nQ7IsOs=";
      priority = 70;
    }
  ];
in {
  flake-file = {
    inputs = {
      lix = {
        url = "https://git.lix.systems/lix-project/lix/archive/main.tar.gz";
        flake = false;
      };
      lix-module.url = "https://git.lix.systems/lix-project/nixos-module/archive/main.tar.gz";

      ncro.url = "github:feel-co/ncro";
    };

    nixConfig = {
      extra-substituters = map (cache: "${cache.url}?priority=${toString (cache.priority or 30)}") caches;
      extra-trusted-public-keys = lib.unique (map (cache: cache.public_key) (lib.filter (cache: cache ? public_key) caches));
      extra-experimental-features = ["pipe-operators"];
      allow-import-from-derivation = true;
    };
  };
  angl.core.nix-config = {
    nixos = {
      config,
      lib,
      pkgs,
      inputs,
      self,
      ...
    }: {
      imports = [
        inputs.lix-module.nixosModules.default
        inputs.ncro.nixosModules.default
      ];

      sops = {
        secrets = lib.flattenSecrets {
          github = {
            github_pat = {
              mode = "0444";
            };
          };
          gitlab = {
            gitlab_pat = {
              mode = "0444";
            };
          };
        };

        templates = {
          "nix-access-tokens.nix" = {
            content = ''
              access-tokens = "github.com=${config.sops.placeholder."github/github_pat"} gitlab.com=${config.sops.placeholder."gitlab/gitlab_pat"}";
            '';
            mode = "0444";
          };
        };
      };
      nix-secrets = {
        secrets = lib.flattenSecrets {
          github = {
            github_pat = {
              mode = "0444";
            };
          };
          gitlab = {
            gitlab_pat = {
              mode = "0444";
            };
          };
        };

        templates = {
          "nix-access-tokens.nix" = {
            content = ''
              access-tokens = "github.com=${config.nix-secrets.secrets."github/github_pat"} gitlab.com=PAT:${config.nix-secrets.secrets."gitlab/gitlab_pat"}";
            '';
            mode = "0444";
          };
        };
      };

      environment = {
        etc = {
          "determinate/config.json".text = lib.toJSON {garbageCollector.strategy = "disabled";};
        };

        extraInit = ''
          if [ -f ${config.nix-secrets.secrets."github/github_pat".path} ]; then
            export GITHUB_TOKEN=$(cat ${config.nix-secrets.secrets."github/github_pat".path})
          fi

          if [ -f ${config.nix-secrets.secrets."gitlab/gitlab_pat".path} ]; then
            export GITLAB_TOKEN=$(cat ${config.nix-secrets.secrets."gitlab/gitlab_pat".path})
          fi
        '';
      };

      nix = {
        channel.enable = false;
        registry =
          (lib.mapAttrs (_: value: {
              flake = value;
            })
            inputs)
          // {
            self.flake = self;
          };

        settings = {
          nix-path = [
            "nixpkgs=${pkgs.path}"
            "nixos-config=${self}"
          ];

          substituters = lib.mkForce [
            (
              if config.services.caddy.enable
              then "https://nix-cache.home.arpa"
              else "http://localhost${config.services.ncro.settings.server.listen}"
            )
          ];

          connect-timeout = 5;
          stalled-download-timeout = 120;

          use-xdg-base-directories = true;
          accept-flake-config = false;

          allowed-users = ["@wheel"];
          trusted-users = ["@wheel"];

          extra-experimental-features = [
            "nix-command"
            "flakes"
            "auto-allocate-uids"
            "cgroups"
            # "pipe-operators"
            "pipe-operator" # lix
          ];

          keep-going = true;

          fallback = true;

          auto-allocate-uids = true;
          use-cgroups = true;

          auto-optimise-store = true;
          allow-import-from-derivation = true;

          # download-buffer-size = 2048 * 1024 * 1024; # 2 GB
        };

        extraOptions = ''
          !include ${config.nix-secrets.templates."nix-access-tokens.nix".path}
        '';
      };

      services = {
        caddy = {
          virtualHosts = {
            "https://nix-cache.home.arpa".extraConfig = "reverse_proxy 127.0.0.1${config.services.ncro.settings.server.listen}";
          };
        };
        ncro = {
          enable = true;
          settings = {
            server.listen = ":9600";
            upstreams =
              map (cache: {
                inherit (cache) url;
                public_key = lib.mkIf (cache ? public_key) cache.public_key;
                priority = cache.priority or 30;
                filters = cache.filters or [];
              })
              caches;
          };
        };
      };
    };
    homeManager = {nix.enable = false;};
  };
}

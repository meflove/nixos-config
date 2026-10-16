{angl, ...}: {
  flake-file.inputs.nix-openclaw = {
    url = "github:openclaw/nix-openclaw";
    inputs = {
      nixpkgs.follows = "nixpkgs";
      home-manager.follows = "home-manager";
    };
  };

  angl.development.ai.openclaw = {
    includes = [
      angl.development.ai.mcp
      angl.core.secrets.nix-secrets
      angl.core.secrets.sops-nix
    ];

    nixos = {
      lib,
      user,
      ...
    }: {
      nix-secrets.secrets = lib.flattenSecrets {
        openclaw = {
          gateway_token = {
            owner = user.userName;
          };
          telegram_bot_token = {
            owner = user.userName;
          };
        };
        ai = {
          opencode_api_key = {
            owner = user.userName;
          };
        };
      };
    };

    homeManager = {
      pkgs,
      inputs,
      osConfig,
      ...
    }: let
      defaultModel = "deepseek-v4.1-flash";

      secretPath = name: osConfig.nix-secrets.secrets.${name}.path;

      openclawCli = inputs.wrappers.lib.wrapPackage ({wlib, ...}: let
        # INFO: https://github.com/nix-community/nix-wrapper-modules/issues/304
        fromFile = path: {
          data = "$(cat ${path})";
          esc-fn = wlib.escapeShellArgWithEnv;
        };
      in {
        inherit pkgs;
        package = pkgs.openclaw;

        env = {
          OPENCLAW_GATEWAY_TOKEN = fromFile (secretPath "openclaw/gateway_token");
        };
      });
    in {
      imports = [inputs.nix-openclaw.homeManagerModules.openclaw];

      home.packages = [pkgs.tg-mtproto-cli];

      systemd.user.services.openclaw-gateway.Install.WantedBy = ["default.target"];

      programs.openclaw = {
        enable = true;

        package = openclawCli;

        bundledPlugins.goplaces.enable = false;

        runtimePackages = [pkgs.tg-mtproto-cli];

        environment = {
          OPENCLAW_GATEWAY_TOKEN = secretPath "openclaw/gateway_token";
          OPENCODE_API_KEY = secretPath "ai/opencode_api_key";
          TELEGRAM_BOT_TOKEN = secretPath "openclaw/telegram_bot_token";
        };

        workspace.bootstrapFiles = {
          agents = ./workspace/AGENTS.md;
          soul = ./workspace/SOUL.md;
          tools = ./workspace/TOOLS.md;
          identity = ./workspace/IDENTITY.md;
          user = ./workspace/USER.md;
        };

        skills = [
          {
            name = "telegram-chat-summary";
            description = "Read a Telegram chat through the user's own MTProto account and summarise it.";
            homepage = "https://github.com/cyberash-dev/tg-mtproto-cli";
            mode = "symlink";
            source = "${./skills/telegram-chat-summary}";
          }
        ];

        config = {
          gateway = {
            mode = "local";
            auth = {
              mode = "token";
              token = {
                source = "env";
                provider = "default";
                id = "OPENCLAW_GATEWAY_TOKEN";
              };
            };
          };

          channels.telegram = {
            enabled = true;
            botToken = {
              source = "env";
              provider = "default";
              id = "TELEGRAM_BOT_TOKEN";
            };
            dmPolicy = "pairing";
          };

          models = {
            mode = "merge";
            providers.opencode-go = {
              # INFO: stay on the route the bundled opencode-go plugin ships in
              # its catalog. Its stream wrapper (dist-runtime/stream-*.mjs) sets
              # `reasoning_effort` for opencode-go/deepseek-v4.1-flash regardless
              # of `api`, and zen's Anthropic surface rejects that field with
              # HTTP 400 "reasoning_effort: requires a native Anthropic Messages
              # target". On the OpenAI-compatible route the field is valid and the
              # catalog's effort ladder (low/high/max) applies.
              api = "openai-completions";
              baseUrl = "https://opencode.ai/inference/go/openai/v1";
              apiKey = {
                source = "env";
                provider = "default";
                id = "OPENCODE_API_KEY";
              };
              models = [
                {
                  id = "deepseek-v4.1-flash";
                  name = "DeepSeek V4.1 Flash";
                }
              ];
            };
          };

          agents.defaults.model.primary = "opencode-go/${defaultModel}";
        };
      };
    };
  };
}

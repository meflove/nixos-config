{angl, ...}: {
  flake-file.inputs = {
    llm-agents.url = "github:numtide/llm-agents.nix";
    nixos-management-skill = {
      url = "github:michalzubkowicz/nixos-management-skill";
      flake = false;
    };
  };

  angl.development.ai.claude = {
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
      imports = [
        ./_lsp.nix
      ];

      nix-secrets = {
        secrets = lib.flattenSecrets {
          ai =
            lib.genAttrs [
              "zai_api_key"
              "opencode_api_key"
            ] (_: {
              owner = user.userName;
            });
        };
      };
    };

    homeManager = {
      lib,
      pkgs,
      osConfig,
      inputs,
      config,
      ...
    }: let
      claude = pkgs.llm-agents.claude-code;
      omc = pkgs.llm-agents.oh-my-claudecode;
      omcRoot = "${omc}/lib/node_modules/oh-my-claude-sisyphus";

      provider = "opencode"; # zai
      # Wrapped claude-code package that injects secrets as environment variables.
      claude-wrapped = inputs.wrappers.lib.wrapPackage ({wlib, ...}: let
        # INFO: https://github.com/nix-community/nix-wrapper-modules/issues/304
        fromFile = path: {
          data = "$(cat ${path})";
          esc-fn = wlib.escapeShellArgWithEnv;
        };
      in {
        inherit pkgs;
        package = claude;

        env =
          {
            GITHUB_PERSONAL_ACCESS_TOKEN = fromFile osConfig.nix-secrets.secrets."github/github_pat".path;
            CONTEXT7_API_KEY = fromFile osConfig.nix-secrets.secrets."mcp/context7_api_key".path;
          }
          // lib.optionalAttrs (provider == "zai") {
            ANTHROPIC_AUTH_TOKEN = fromFile osConfig.nix-secrets.secrets."ai/zai_api_key".path;
          }
          // lib.optionalAttrs (provider == "opencode") {
            ANTHROPIC_API_KEY = fromFile osConfig.nix-secrets.secrets."ai/opencode_api_key".path;
          };
      });

      claudeSkills = pkgs.symlinkJoin {
        name = "claude-skills";
        paths = [
          ./skills
          (pkgs.runCommand "nixos-managing-skill" {} ''
            mkdir -p $out/nixos-managing
            cp -r ${inputs.nixos-management-skill}/nixos-managing/. $out/nixos-managing/
          '')
        ];
      };

      omcPlugin = pkgs.runCommand "claude-code-oh-my-claudecode" {} ''
        mkdir -p "$out"

        shopt -s dotglob nullglob
        for entry in ${omcRoot}/*; do
          ln -s "$entry" "$out/$(basename "$entry")"
        done

        rm -f "$out/.claude-plugin"
        mkdir -p "$out/.claude-plugin"
        install -m644 ${omcPluginManifest} "$out/.claude-plugin/plugin.json"
      '';

      omcPluginManifest =
        (pkgs.formats.json {}).generate "oh-my-claudecode-plugin.json"
        (removeAttrs
          (builtins.fromJSON (builtins.readFile "${omcRoot}/.claude-plugin/plugin.json"))
          ["commands" "skills"]);

      omcUsageProvider = import ./_usage-provider.nix {
        inherit pkgs;
        apiKeyPath = osConfig.nix-secrets.secrets."ai/opencode_api_key".path;
      };
    in {
      sops = {
        secrets = lib.flattenSecrets {
          ai = lib.genAttrs [
            "zai_api_key"
            "openrouter_api_key"
          ] (_: {});
        };
      };

      programs.claude-code = {
        enable = true;
        enableMcpIntegration = true;
        package = claude-wrapped;

        context =
          pkgs.concatText "claude-context" [
            ../PROMPT.md
            ./CLAUDE.md
            "${omcRoot}/docs/CLAUDE.md"
          ]
          |> builtins.readFile;

        skills = claudeSkills.outPath;
        configDir = "${config.xdg.configHome}/claude";

        plugins = {
          oh-my-claudecode = omcPlugin;
        };

        settings = {
          alwaysThinkingEnabled = true;
          showThinkingSummaries = true;

          tui = "fullscreen";

          attribution = {
            commit = "";
            pr = "";
            sessionUrl = false;
          };

          autoMode = {
            allow = [
              "$defaults"
              "Allow running vcs commands (jj, git) that are safe to run without rewriting the repo"
              "Allow running all find, grep, glob, log and etc. research commands"
              "Allow runnig all read-only commands"
            ];
          };
          permissions = {
            defaultMode = "default";
            denyInsteadOfPrompting = false;

            allow = [
              "Agent"
              "Bash(git log *)"
              "Bash(grep *)"
              "Bash(find *)"
              "Glob"
              "Grep"
              "Read"
              "WebFetch"
              "WebSearch"
            ];
          };

          autoCompactEnabled = true;
          autoCompactWindow = 1000000;

          model = "opusplan";
          modelSettings = {
            sonnet = {
              effortLevel = "high";
            };
            opus = {
              effortLevel = "medium";
            };
            fable = {
              effortLevel = "xhigh";
            };
            haiku = {
              effortLevel = "low";
            };
          };

          env = lib.mkMerge [
            {
              API_TIMEOUT_MS = "3000000";
              DISABLE_TELEMETRY = true;
              CLAUDE_CODE_AUTO_MODE_SERVER = false;
              CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = true;
              CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY = true;
              CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = true;
              DISABLE_AUTOUPDATER = true;
            }

            (lib.mkIf (provider == "opencode") {
              ANTHROPIC_BASE_URL = "https://opencode.ai/zen/go";
              ANTHROPIC_DEFAULT_OPUS_MODEL = "qwen3.8-max[1m]";
              ANTHROPIC_DEFAULT_SONNET_MODEL = "deepseek-v4.1-flash[1m]";
              ANTHROPIC_DEFAULT_HAIKU_MODEL = "glm-5.3-flash[1m]";
              ANTHROPIC_DEFAULT_FABLE_MODEL = "qwen3.8-max[1m]";
            })

            (lib.mkIf (provider == "zai") {
              ANTHROPIC_BASE_URL = "https://api.z.ai/api/anthropic";
              ANTHROPIC_DEFAULT_OPUS_MODEL = "glm-5.3";
              ANTHROPIC_DEFAULT_SONNET_MODEL = "glm-5.3";
              ANTHROPIC_DEFAULT_HAIKU_MODEL = "glm-5.3-flash";
            })
          ];

          omcHud = {
            preset = "focused";
            elements = {
              omcLabel = false;
              model = false;
              contextBar = false;
              sessionHealth = false;
              showCallCounts = false;
              updateNotification = false;
              agentsFormat = "codes";
            };
            # OMC's built-in usage provider only knows Anthropic OAuth, z.ai,
            # MiniMax and Kimi, so with ANTHROPIC_BASE_URL pointing at
            # opencode it renders `[usage: set omcHud.rateLimitsProvider]`.
            # The provider command reads the opencode Go plan quota from the
            # same gateway. `timeoutMs` is above OMC's 800 ms default because
            # a round trip to the endpoint measures ~0.75 s.
            rateLimitsProvider = {
              type = "custom";
              command = "${omcUsageProvider}/bin/omc-usage-opencode";
              timeoutMs = 3000;
            };
          };

          statusLine = {
            type = "command";
            command = import ./_statusline.nix {inherit pkgs omc;} |> lib.getExe;
          };
        };
      };

      home = {
        packages = [omc pkgs.nodejs_24 pkgs.ruby];
        file = {
          "${config.xdg.configHome}/claude/hud/omc-hud.mjs".source = "${omcRoot}/scripts/lib/hud-wrapper-template.txt";
          "${config.xdg.configHome}/claude/hud/lib/config-dir.mjs".source = "${omcRoot}/scripts/lib/config-dir.mjs";

          "${config.xdg.configHome}/claude/.omc-config.json".text = builtins.toJSON {
            setupCompleted = "2026-09-09";
            setupVersion = lib.getVersion omc;
            team.ops = {
              maxAgents = 5;
              defaultAgentType = "claude";
              monitorIntervalMs = 30000;
              shutdownTimeoutMs = 15000;
            };
          };
        };
      };
    };
  };
}

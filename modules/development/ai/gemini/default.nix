{angl, ...}: {
  angl.development.ai.gemini = {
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
      nix-secrets = {
        secrets = lib.flattenSecrets {
          ai = {
            gemini_api_key = {
              owner = user.userName;
            };
          };
        };
      };
    };

    homeManager = {
      config,
      lib,
      pkgs,
      osConfig,
      ...
    }: let
      gemini-wrapped = pkgs.symlinkJoin {
        name = "gemini-cli-wrapped";
        paths = [pkgs.llm-agents.gemini-cli];
        buildInputs = [pkgs.makeWrapper];
        postBuild = ''
          wrapProgram $out/bin/gemini \
            --run 'export GEMINI_API_KEY=$(cat ${osConfig.nix-secrets.secrets."ai/gemini_api_key".path})' \
            --run 'export GITHUB_PERSONAL_ACCESS_TOKEN=$(cat ${osConfig.nix-secrets.secrets."github/github_pat".path})' \
            --run 'export CONTEXT7_API_KEY=$(cat ${osConfig.nix-secrets.secrets."mcp/context7_api_key".path})'
        '';
      };

      # Remove 'type' key from MCP server configuration for compatibility
      removeTypeFromServers = servers:
        servers
        |> lib.mapAttrs (_: server: lib.removeAttrs server ["type"]);
    in {
      sops = {
        secrets = lib.flattenSecrets {
          ai = {
            gemini_api_key = {};
          };
        };
      };

      home = {
        packages = lib.attrValues {
          inherit
            (pkgs)
            geminicommit
            nodejs
            ;
        };
      };

      programs.antigravity-cli = {
        enable = true;
        package = gemini-wrapped;
        useLegacyGeminiConfig = true;

        context = {
          GEMINI = builtins.readFile ./GEMINI.md;
        };

        settings = {
          mcpServers = removeTypeFromServers config.programs.mcp.servers;

          context.fileName = ["GEMINI.md"];

          security = {
            auth = {
              selectedType = "gemini-api-key";
            };
          };

          tools = {
            exclude = ["ShellTool(rm -rf)"];
          };

          general = {
            preferredEditor = lib.getExe pkgs.editor;

            checkpointing = {
              enabled = false;
            };
          };
        };
      };
    };
  };
}

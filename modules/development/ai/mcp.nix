{angl, ...}: {
  flake-file.inputs.mcp-nixos = {
    url = "github:utensils/mcp-nixos";
  };

  angl.development.ai.mcp = {
    includes = [
      angl.core.secrets.nix-secrets
      angl.core.secrets.sops-nix
    ];

    nixos = {
      lib,
      user,
      ...
    }: {
      nix-secrets.secrets = lib.flattenSecrets {
        github = {
          github_pat = {
            owner = user.userName;
          };
        };
        mcp = {
          context7_api_key = {
            owner = user.userName;
          };
        };
      };
    };

    homeManager = {
      lib,
      pkgs,
      host,
      inputs,
      osConfig,
      ...
    }: {
      sops = {
        secrets = lib.flattenSecrets {
          github = {
            github_pat = {};
          };
          mcp = {
            context7_api_key = {};
          };
        };
      };

      programs.mcp = {
        enable = true;
        servers = {
          context7 = {
            type = "http";
            url = "https://mcp.context7.com/mcp";
            headers = {
              CONTEXT7_API_KEY = "{env:CONTEXT7_API_KEY}";
            };
          };

          github = {
            command = lib.getExe pkgs.github-mcp-server;
            args = ["stdio"];
            env = {
              GITHUB_PERSONAL_ACCESS_TOKEN.file = osConfig.nix-secrets.secrets."github/github_pat".path;
            };
          };

          nixos = {
            command = lib.getExe inputs.mcp-nixos.packages.${host.system}.default;
          };

          mcp-read-website-fast = {
            command = "${lib.getExe' pkgs.bun "bunx"}";
            args = [
              "-y"
              "@just-every/mcp-read-website-fast"
            ];
          };
        };
      };
    };
  };
}

{self, ...}: {
  flake-file.inputs = {
    angeldust-nvimWrap = {
      url = "git+https://tangled.org/did:plc:tnajjjjypb4b57xv7tjpv3is";
      inputs = (import ../parts/_lib.nix).mkNativeInputs [] self.inputs.angeldust-nvimWrap.inputs;
    };
  };

  angl.development.editor = {
    host,
    user,
    ...
  }: {
    nixos = {
      config,
      lib,
      inputs,
      ...
    }: {
      nixpkgs.overlays = [
        (_final: prev: {
          editor = inputs.wrappers.lib.wrapPackage ({wlib, ...}: let
            # INFO: https://github.com/nix-community/nix-wrapper-modules/issues/304
            fromFile = path: {
              data = "$(cat ${path})";
              esc-fn = wlib.escapeShellArgWithEnv;
            };
          in {
            pkgs = prev;
            package = inputs.angeldust-nvimWrap.packages.${host.system}.default;

            env = {
              GITHUB_COPILOT_TOKEN = fromFile config.nix-secrets.secrets."ai/copilot_oauth".path;
              OPENROUTER_API_KEY = fromFile config.nix-secrets.secrets."ai/openrouter_api_key".path;
              ANTHROPIC_API_KEY = fromFile config.nix-secrets.secrets."ai/zai_api_key".path;
            };
          });
        })
      ];

      nix-secrets = {
        secrets = lib.flattenSecrets {
          ai =
            lib.genAttrs [
              "copilot_oauth"
              "openrouter_api_key"
              "zai_api_key"
            ]
            (_: {owner = user.userName;});
        };
      };
    };

    homeManager = {
      lib,
      pkgs,
      ...
    }: {
      sops = {
        secrets = lib.flattenSecrets {
          ai = {
            copilot_oauth = {};
            openrouter_api_key = {};
            zai_api_key = {};
          };
        };
      };
      home = {
        packages = [
          pkgs.editor
        ];

        sessionVariables = {
          EDITOR = lib.getExe pkgs.editor;
        };
      };

      editorconfig = {
        enable = true;

        settings = {
          "*" = {
            charset = "utf-8";
            end_of_line = "lf";
            trim_trailing_whitespace = true;
            insert_final_newline = true;
            indent_style = "space";
            indent_size = 2;
          };

          "*.rs" = {
            indent_size = 4;
          };
        };
      };
    };
  };
}

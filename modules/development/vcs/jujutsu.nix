{angl, ...}: {
  flake-file.inputs = {
    jujutsu.url = "github:jj-vcs/jj";
    jj-hooks.url = "github:mattwilkinsonn/jj-hooks";
  };

  angl.development.vcs.jujutsu = {
    includes = [angl.core.ssh-gpg];

    nixos = {
      config,
      user,
      ...
    }: {
      nix-secrets = {
        templates.allowed_signers = {
          content = "meflov3r@icloud.com ${config.nix-secrets.secrets."ssh-gpg/users/angeldust/ssh_pub"}";
          owner = user.userName;
        };
      };

      environment.sessionVariables.PREK_ALLOW_NO_CONFIG = "1";
    };

    homeManager = {
      config,
      lib,
      pkgs,
      host,
      inputs,
      osConfig,
      user,
      ...
    }: {
      home.packages = lib.attrValues {
        inherit
          (pkgs)
          diffnav # Diff viewer for git
          delta # diff viewer
          prek # hook runner;
          ;
      };
      programs = {
        jjui.enable = true;
        delta = {
          enable = true;
        };
        jujutsu = {
          enable = true;
          package = inputs.jujutsu.packages.${host.system}.default;

          settings = {
            inherit (config.programs.git.settings) user;

            signing = {
              key = config.programs.git.settings.user.signingkey;
              backend = "gpg";
              behavior = "drop";
            };
            revsets = {
              git-sign-on-push = "~signed() & mine()";
            };

            ui = {
              editor = lib.getExe pkgs.editor;
              show-cryptographic-signatures = true;
            };

            git = {
              fetch = "origin";
              push = "origin";
              write-change-id-header = true;
              private-commits = "description(glob:'wip:*')";
            };

            remotes.origin.auto-track-bookmarks = "main";

            "jj-hooks".setup = [
              {
                name = "link generated pre-commit config";
                run = [
                  "bash"
                  "-c"
                  ''if [ ! -e .pre-commit-config.yaml ] && [ -e "$JJ_HOOKS_WORKSPACE/.pre-commit-config.yaml" ]; then ln -s "$JJ_HOOKS_WORKSPACE/.pre-commit-config.yaml" .pre-commit-config.yaml; fi''
                ];
              }
            ];

            "--scope" = [
              {
                "--when" = {
                  commands = ["diff" "show"];
                };
                ui = {
                  pager = "diffnav";
                  diff-formatter = ":git";
                };
              }
              {
                "--when" = {
                  environments = ["GIT_HOST=github"];
                };
                user = {
                  name = "meflove";
                  email = "meflov3r@icloud.com";
                };
              }

              {
                "--when" = {
                  environments = ["GIT_HOST=tangled"];
                };
                user = {
                  name = "angeldust.tngl.sh";
                };
                signing = {
                  key = "/home/${user.userName}/.ssh/id_ed25519.pub";
                  backend = "ssh";
                  backends.ssh.allowed-signers = osConfig.nix-secrets.templates.allowed_signers.path;
                };
              }
            ];

            aliases = let
              jj-hooks = lib.getExe inputs.jj-hooks.packages.${host.system}.default;
            in {
              init = ["git" "init" "--colocate"];
              g = ["git"];
              cma = ["commit" "-m"];
              clone = ["git" "clone"];
              fetch = ["git" "fetch"];
              push = ["util" "exec" "--" jj-hooks "push"];
              check = ["util" "exec" "--" jj-hooks "run"];
              logall = ["log" "-r" "all()"];
            };
          };
        };
      };
    };
  };
}

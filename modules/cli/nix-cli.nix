_: {
  flake-file.inputs = {
    nixos-cli.url = "github:nix-community/nixos-cli";
    nh.url = "github:nix-community/nh";
    nix-update.url = "github:Mic92/nix-update";
    nix-index.url = "github:nix-community/nix-index";
    nix-index-database.url = "github:nix-community/nix-index-database";
  };
  angl.cli.nix-cli = {
    nixos = {
      lib,
      pkgs,
      host,
      inputs,
      ...
    }: {
      imports = [
        inputs.nix-index-database.nixosModules.nix-index
        inputs.nixos-cli.nixosModules.nixos-cli
      ];

      environment = {
        sessionVariables.NIXOS_CONFIG = host.flakeDir;
        systemPackages = lib.attrValues {
          inherit
            (pkgs)
            # Nix related tools
            nom-rom
            nix-update
            rom
            ;
        };
      };

      programs = {
        nh = {
          enable = true;
          package = inputs.nh.packages.${host.system}.default;

          flake = host.flakeDir;

          clean = {
            enable = true;
            dates = "daily";
            extraArgs = "--keep-since 3d --keep 3 --no-direnv";
          };
        };

        nixos-cli = {
          enable = true;
          package = pkgs.nixos-cli;

          option-cache.enable = true;
          settings = {
            config_location = "${host.flakeDir}#${host.name}";

            differ = {
              tool = "command";
              command = [
                (lib.getExe pkgs.dix)
                "diff"
                "--full"
              ];
            };
            apply = {
              ignore_dirty_tree = true;
              reexec_as_root = true;
              use_nom = true;
            };
            rollback.enable = true;
          };
        };

        nix-index-database = {
          enable = true;
          comma.enable = true;
        };
      };

      systemd.services.nh-clean.serviceConfig = {
        IOSchedulingClass = "idle";
        Nice = 19;
      };
    };

    homeManager = {
      pkgs,
      inputs,
      ...
    }: {
      imports = [inputs.nix-index-database.homeModules.nix-index];
      programs = {
        nix-your-shell = {
          enable = true;

          nix-output-monitor = {
            enable = true;
            package = pkgs.nom-rom;
          };
        };
      };
    };
  };
}

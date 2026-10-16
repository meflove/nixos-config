{
  flake-file.inputs = {
    nix-gaming.url = "github:fufexan/nix-gaming";
    linuwowo.url = "github:loystonpais/linuwowo";
    freesmlauncher.url = "github:FreesmTeam/FreesmLauncher";
    steam-config-nix = {
      url = "github:different-name/steam-config-nix";
    };
    nix-ld.url = "github:nix-community/nix-ld";
  };

  angl.desktop.gaming = {
    nixos = {
      config,
      lib,
      pkgs,
      host,
      inputs,
      user,
      ...
    }: let
      # wine = pkgs.wineWow64Packages.stagingFull;
      wine = pkgs.nix-gaming.wine-tkg;
    in {
      imports = [
        inputs.nix-gaming.nixosModules.wine
        inputs.linuwowo.nixosModules.default
        inputs.nix-ld.nixosModules.nix-ld
        inputs.steam-config-nix.nixosModules.default
      ];

      boot = {
        kernelModules = [
          "ntsync"
        ];
      };

      users.users = {
        ${user.userName} = {
          extraGroups = [
            "gamemode"
          ];
        };
      };

      services.udev.packages = [
        (pkgs.writeTextFile {
          name = "ntsync-udev-rules";
          text = ''KERNEL=="ntsync", MODE="0660", TAG+="uaccess"'';
          destination = "/etc/udev/rules.d/70-ntsync.rules";
        })
      ];

      programs = {
        linuwowo = {
          enable = true;
          json = ./${host.name}.json;
        };

        nix-ld.dev = {
          enable = true;
        };

        wine = {
          enable = true;
          package = wine;
          binfmt = true;
          ntsync = true;
        };
        gamemode = {
          enable = true;

          settings.general.inhibit_screensaver = 0;
        }; # for performance mode

        steam = {
          enable = true; # install steam
          package = pkgs.steam.override {
            extraProfile =
              # bash
              ''
                export PROTON_ENABLE_WAYLAND=1
                export PROTON_LOCAL_SHADER_CACHE=1
                export PROTON_USE_NTSYNC=1
                export LOW_LATENCY_LAYER=1
                export LOW_LATENCY_LAYER_REFLEX=1
                export __GL_SHADER_DISK_CACHE_SKIP_CLEANUP=1
                export __GL_SHADER_DISK_CACHE_SIZE=12884901888

              '';
          };
          extraCompatPackages = with pkgs; [
            proton-ge-bin
            nur.repos.vladexa.proton-cachyos-v3
            angeldust-pkgs.proton-linuwux
          ];

          gamescopeSession = {
            enable = true;
            args = [
              "-W 2560"
              "-H 1440"
              "-r 144"
            ];
          };

          config = {
            enable = true;
            desktopEntries.enable = true;
            onSteamRunning = "close";
            defaultCompatTool = pkgs.proton-ge-bin;

            apps = let
              gamemode = lib.getExe config.programs.gamemode.package;
              gamescope = lib.getExe config.programs.gamescope.package;
            in {
              # Overwatch 2
              "2357570" = {
                wrappers = [
                  gamemode
                ];
                env = {
                  DXVK_HUD = "compiler";
                  VKD3D_FEATURE_LEVEL = "12_2";

                  DXVK_CONFIG = "dxvk.trackPipelineLifetime = True; dxvk.enableAsync = True;";
                };
                args = [
                  "-dx12"
                ];
              };
              # Deadlock
              "1422450" = {
                wrappers = [
                  gamescope
                  "-W"
                  "2560"
                  "-H"
                  "1440"
                  "-r"
                  "144"
                  "-f"
                  "--"
                  gamemode
                ];
                env = {
                  "__GL_SHADER_DISK_CACHE_PATH" = "/home/${user.userName}/.cache/games/deadlock/";
                };
                args = [
                  "-nojoy"
                  "-vulkan"
                  "-nosteamcontroller"
                  "-nohltv"
                  "-particles 1"
                  "-softparticlesdefaultoff"
                  "-particle_disable_diffuse"
                ];
                files.game = {
                  place."game/citadel/gameinfo.gi".source = ./gameinfo.gi;
                  patch."game/citadel/cfg/autoexec.cfg" = {
                    format = "sourceConvars";
                    content = {
                      engine_low_latency_sleep_after_client_tick = 1;
                      "set shadows" = 0;
                      cl_updaterate = 60;
                      cl_interp_ratio = 1;
                      cl_resend = 0;
                      cl_ragdoll_limit = 0;
                      func_break_max_pieces = 0;
                      fps_max = 0;
                      fps_max_tools = 0;
                      fps_max_ui = 120;
                      mobile_fps_increase_during_touch = true;
                    };
                    createIfMissing = true;
                  };
                };
              };
            };
          };
        };

        gamescope = {
          enable = true;
          enableWsi = true;
          capSysNice = false;
          package = pkgs.gamescope_git;

          args = [
            "-W 2560"
            "-H 1440"
            "-r 144"
          ];
        };
      };

      # virtualisation.waydroid = {
      #   enable = true;
      #   package = pkgs.waydroid-nftables;
      # };
      #
      # systemd.tmpfiles.settings = {
      #   "10-waydroid-config" = {
      #     "/var/lib/waydroid/waydroid_base.prop" = {
      #       "f+" = {
      #         user = "root";
      #         group = "root";
      #         mode = "0644";
      #         argument = "ro.hardware.gralloc=default\nro.hardware.egl=swiftshader\nsys.use_memfd=true";
      #       };
      #     };
      #   };
      # };

      hardware = {
        xone.enable = true;
        new-lg4ff.enable = true;
      };

      environment.systemPackages = lib.attrValues {
        inherit
          (pkgs)
          logiops
          ;
      };

      system.userActivationScripts = {
        gamesDirDlls = {
          text =
            # bash
            ''
              GAMES_DIR="/home/${user.userName}/.wine"
              wine=${lib.getExe config.programs.wine.package}

              if [[ -d "$GAMES_DIR" ]]; then
                export WINEPREFIX="$GAMES_DIR"

                ln -sf ${pkgs.nix-gaming.dxvk-w64}/bin/*.dll "$GAMES_DIR/drive_c/windows/system32/"
                ln -sf ${pkgs.nix-gaming.dxvk-nvapi-w64}/bin/*.dll "$GAMES_DIR/drive_c/windows/system32/"
                ln -sf ${pkgs.nix-gaming.vkd3d-proton-w64}/bin/*.dll "$GAMES_DIR/drive_c/windows/system32/"
                ln -sf ${config.hardware.nvidia.package}/lib/nvidia/wine/*.dll "$GAMES_DIR/drive_c/windows/system32/"

                # dxvk
                $wine reg add 'HKEY_CURRENT_USER\Software\Wine\DllOverrides' /v d3d8 /d native,builtin /f
                $wine reg add 'HKEY_CURRENT_USER\Software\Wine\DllOverrides' /v d3d9 /d native,builtin /f
                $wine reg add 'HKEY_CURRENT_USER\Software\Wine\DllOverrides' /v d3d10core /d native,builtin /f
                $wine reg add 'HKEY_CURRENT_USER\Software\Wine\DllOverrides' /v d3d11 /d native,builtin /f
                $wine reg add 'HKEY_CURRENT_USER\Software\Wine\DllOverrides' /v dxgi /d native,builtin /f

                # dxvk-nvapi
                $wine reg add 'HKEY_CURRENT_USER\Software\Wine\DllOverrides' /v nvapi /d native,builtin /f
                $wine reg add 'HKEY_CURRENT_USER\Software\Wine\DllOverrides' /v nvapi64 /d native,builtin /f

                # vkd3d
                $wine reg add 'HKEY_CURRENT_USER\Software\Wine\DllOverrides' /v d3d12 /d native,builtin /f
                $wine reg add 'HKEY_CURRENT_USER\Software\Wine\DllOverrides' /v d3d12core /d native,builtin /f

                echo "Succesfully installed dlls for \"Games\" dir"
              else
                echo "There is no \"Games\" dir"
              fi
            '';
        };
        kron4ekDlls = let
          installDlls = game: dir:
          # bash
          ''
            GAME_DIR="/home/${user.userName}/Games/${dir}"

            if [[ -d "$GAME_DIR" ]]; then
              mkdir -p "$GAME_DIR/game_info/dlls"

              ln -sf ${config.programs.wine.package}/lib/wine/x86_64-windows/d3dcompiler_*.dll "$GAME_DIR/game_info/dlls/"

              ln -sf ${pkgs.nix-gaming.dxvk-w64}/bin/*.dll "$GAME_DIR/game_info/dlls/"
              ln -sf ${pkgs.nix-gaming.dxvk-nvapi-w64}/bin/*.dll "$GAME_DIR/game_info/dlls/"
              ln -sf ${pkgs.nix-gaming.vkd3d-proton-w64}/bin/*.dll "$GAME_DIR/game_info/dlls/"
              ln -sf ${config.hardware.nvidia.package}/lib/nvidia/wine/*.dll "$GAME_DIR/game_info/dlls/"


              echo "Succesfully installed dlls for ${game}"
            else
              echo "There is no ${game} dir \"$GAME_DIR\""
            fi
          '';
        in {
          text =
            (installDlls "Cyberpunk 2077" "Cyberpunk 2077")
            + (installDlls "Marvel’s Spider-Man Remastered" "SpiderMan_Linux")
            + (installDlls "The Farmer Was Replaced" "The_Farmer_Was_Replaced");
        };
        linuxRulez = let
          setupLinuxRuleZ = dir:
          # bash
          ''
            GAME_DIR="/home/${user.userName}/Games/${dir}"

            if [[ -d "$GAME_DIR/game/bin/umu" ]]; then
              ln -sfn ${lib.getExe' pkgs.umu-launcher "umu-run"} "$GAME_DIR/game/bin/umu/umu-run"
              mkdir -p "$GAME_DIR/game/home"
              echo "Linked system umu-run for ${dir}"
            fi

            if [[ -d "$GAME_DIR/game/wine" ]]; then
              [[ -L "$GAME_DIR/game/wine" ]] || rm -rf "$GAME_DIR/game/wine"
              ln -sfn ${pkgs.angeldust-pkgs.proton-linuwux.out} "$GAME_DIR/game/wine"
              echo "Linked Proton-LinUwUx-patch for ${dir}"
            fi
          '';
        in {
          text = setupLinuxRuleZ "Assassins_Creed_Odyssey";
        };
      };
    };

    homeManager = {
      config,
      lib,
      pkgs,
      inputs,
      osConfig,
      user,
      ...
    }: {
      imports = [inputs.steam-config-nix.homeModules.default];

      home = {
        file = {
          ".config/heroic/tools/proton/Proton-LinUwUx-patch".source =
            pkgs.angeldust-pkgs.proton-linuwux;
          ".steam/root/compatibilitytools.d/Proton-LinUwUx-patch".source =
            pkgs.angeldust-pkgs.proton-linuwux;
        };

        packages = let
          _heroic = pkgs.heroic.override {
            extraPkgs = _pkgs': [
              osConfig.programs.gamescope.package
              osConfig.programs.gamemode.package
            ];
          };
          osu-stable = inputs.nix-gaming.packages.${pkgs.stdenv.hostPlatform.system}.osu-stable;
        in
          lib.attrValues
          {
            inherit
              (pkgs)
              # stuff
              protonup-ng
              cabextract
              umu-launcher
              # for linuxRuleZ scripts
              zenity
              ## Games
              freesmlauncher
              # veloren
              # mindustry-wayland
              # shattered-pixel-dungeon
              # osu-lazer-bin
              ;
            inherit
              (pkgs.nix-gaming)
              winetricks-git
              ;
            inherit
              # heroic
              osu-stable
              ;
          };

        sessionVariables = {
          STEAM_COMPAT_TOOLS_PATH = "/home/${user.userName}/.steam/root/compatibilitytools.d";
        };
      };

      systemd.user.services = {
        steam-autostart = {
          Unit = {
            PartOf = ["graphical-session.target"];
            After = ["graphical-session.target"];
          };

          Install = {
            WantedBy = ["graphical-session.target"];
          };

          Service = {
            ExecStart = lib.concatStringsSep " " [
              (lib.getExe osConfig.programs.steam.package)
              "-nochatui"
              "-nofriendsui"
              "-silent"
            ];
            Restart = "always";
          };
        };
      };

      programs = {
        mangohud = {
          enable = true;
          package = pkgs.mangohud_git;
          settingsPerApplication = {
            wine-Overwatch = {
              fps = true;
              display_server = true;
              winesync = true;
              frametime = false;
              frame_timing = false;
              cpu_stats = false;
              gpu_stats = false;
            };
          };
        };
        lutris = {
          enable = true;
          package = pkgs.master.lutris;

          runners = {
            wine = {
              settings = {
                system.game_path = "/home/${user.userName}/Lutris";
                runner = {
                  runner_executable = "${osConfig.programs.wine.package}/bin/wine";
                  version = "system";
                };
              };
            };
          };
          extraPackages = with pkgs; [
            config.programs.mangohud.package
            osConfig.programs.gamescope.package
            osConfig.programs.gamemode.package
            nix-gaming.winetricks-git
            umu-launcher
            vulkan-tools
          ];
          protonPackages = osConfig.programs.steam.extraCompatPackages;
          steamPackage = osConfig.programs.steam.package;
        };
      };
    };
  };
}

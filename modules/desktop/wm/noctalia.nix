{
  flake-file.inputs = {
    noctalia.url = "github:noctalia-dev/noctalia";
  };

  angl.desktop.wm.noctalia = {
    nixos = _: {
      nix-secrets = {
        secrets = {
          apple_app_pass = {
            mode = "0644";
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
    }: let
      gtkPython = let
        interpreter = pkgs.python3.withPackages (
          ps:
            with ps; [
              pillow
              psutil
              pygobject3
            ]
        );
      in
        pkgs.stdenv.mkDerivation {
          name = "noctalia-gtk-python";

          dontUnpack = true;
          dontConfigure = true;

          nativeBuildInputs = [
            pkgs.gobject-introspection
            pkgs.makeWrapper
            pkgs.wrapGAppsHook4
          ];
          buildInputs = [
            pkgs.adwaita-icon-theme
            pkgs.dejavu_fonts
            pkgs.gtk3
            pkgs.gtk4
            pkgs.gtk4-layer-shell
            pkgs.hicolor-icon-theme
          ];

          installPhase = ''
            runHook preInstall

            for name in python python3; do
              makeWrapper ${interpreter}/bin/python3 "$out/bin/$name" \
                --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [pkgs.gtk4-layer-shell]}
            done

            runHook postInstall
          '';
        };

      noctalia = inputs.wrappers.lib.wrapPackage (_: {
        inherit pkgs;
        package = inputs.noctalia.packages.${host.system}.default;
        runtimePkgs = [
          gtkPython
          pkgs.glib
        ];
      });
    in {
      imports = [inputs.noctalia.homeModules.default];
      home.packages = lib.attrValues {
        inherit
          (pkgs)
          # Shelf plugin deps
          wl-clipboard
          xdg-utils
          # Qrcode
          qrencode
          ;
      };

      programs.noctalia = {
        enable = true;
        systemd.enable = true;
        package = noctalia;

        settings = {
          plugins = {
            enabled = ["noctalia/timer" "alok-debnath/shelf" "yocraft/qrcode"];
          };

          widget = {
            bar.type = "noctalia/timer:bar";
            shelf.type = "alok-debnath/shelf:shelf";
          };
          plugin_settings = {
            "alok-debnath/shelf" = {
              python = lib.getExe' gtkPython "python3";
              shortcut = "";
              window_position = "cursor";
            };
            "yocraft/qrcode" = {
              close_on_copy = true;
              panel_open_near_click = true;
              panel_placement = "attached";
              panel_position = "auto";
              titlebar = false;
            };
          };

          idle = {
            behavior_order = ["pre-lock" "lock" "screen-off"];
            behavior = {
              pre-lock = {
                enabled = true;
                timeout = 9 * 60;
                action = "command";
                command = "${lib.getExe' pkgs.libnotify "notify-send"} -i dialog-information -u normal 'LOCK' 'Locking in 1 minute' -t 60000";
              };

              lock = {
                enabled = true;
                timeout = 10 * 60;
                action = "lock";
              };

              screen-off = let
                noctalia-cli = lib.getExe noctalia;
                openrgb = lib.getExe osConfig.services.hardware.openrgb.package;
                openrgbEnabled = osConfig.services.hardware.openrgb.enable or false;
                run = lib.concatStringsSep "; ";
              in {
                timeout = 15 * 60;
                action = "command";
                command =
                  run
                  (
                    ["${noctalia-cli} msg dpms-off"]
                    ++ lib.optionals openrgbEnabled [
                      "${openrgb} --noautoconnect -d ZET -m Off"
                      "${openrgb} --noautoconnect -d MSI -z 1 -sz 30 -m Static -c 000000 -b 100"
                      "${openrgb} --noautoconnect -d MSI -z 2 -sz 30 -m Static -c 000000 -b 100"
                    ]
                  );
                resume_command =
                  run
                  (
                    ["${noctalia-cli} msg dpms-on"]
                    ++ lib.optionals openrgbEnabled [
                      "${openrgb} --noautoconnect -d ZET -m Vortex -s 0"
                      "${openrgb} --noautoconnect -d MSI -z 1 -sz 30 -z 2 -sz 30 -m \"Rainbow wave\" -b 100"
                    ]
                  );
              };
            };
          };

          shell = {
            time_format = "{:%H:%M}";
            date_format = "%A, %d %B %Y";

            avatar_path = ../../../pics/lovely.jpg;

            settings_window_translucent = true;

            launch_apps_as_systemd_services = true;
            umbriel_audio_provider_enabled = true;
            polkit_agent = true;

            screen_time_enabled = true;

            screenshot = {
              confirm_region = true;
              copy_to_clipboard = true;
              remember_last_region = true;
              save_to_file = false;
              show_cursor = true;
            };

            clipboard_auto_paste = "off";
            clipboard_history_max_entries = 10000;

            panel.open_near_click_control_center = true;

            launcher = {
              auto_paste = "off";
              show_session_button = false;
            };
          };

          bluetooth = {
            connect_when_enabled = true;
            connection_notifications = true;
          };

          location = {
            address = "Barnaul, Russia";
          };

          calendar = {
            enabled = true;
            account = {
              personal_icloud = {
                credential_source = "file";
                name = "iCloud";
                password_file = osConfig.nix-secrets.secrets.apple_app_pass.path;
                provider = "icloud";
                type = "caldav";
                username = "meflov3r@icloud.com";
              };
            };
          };

          control_center = {
            width = 850;

            hidden_tabs = [
              "monitor"
              "power"
              "network"
            ];

            media.show_visualizer = false;

            show_shortcut_labels = false;
            shortcuts = [
              {
                type = "bluetooth";
              }
              {
                type = "caffeine";
              }
              {
                type = "nightlight";
              }
              {
                type = "notification";
              }
              {
                type = "yocraft/qrcode:shortcut";
              }
            ];
          };

          bar.default = {
            position = "left";
            thickness = 38;
            scale = 1.05;
            font_scale = 1.10;
            margin_ends = 0;
            radius = 0;
            reserve_space = true;

            capsule = true;
            capsule_fill = "surface_container_high";

            start = ["volume" "bluetooth" "shelf"];
            center = ["workspaces"];
            end = ["tray" "keyboard_layout" "bar" "clock" "notifications" "control-center"];
          };
        };
      };
    };
  };
}

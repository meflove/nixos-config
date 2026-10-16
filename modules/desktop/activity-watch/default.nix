_: let
  port = 5600;
  host = "activitywatch.home.arpa";
in {
  angl.desktop.activity-watch = {
    nixos = _: {
      nixpkgs.overlays = [
        (final: prev: let
          python3Packages = prev.python3Packages.overrideScope (_: py: {
            peewee = py.peewee_3;
          });
          aw = prev.callPackage "${prev.path}/pkgs/applications/office/activitywatch/default.nix" {
            inherit python3Packages;
          };
        in {
          aw-qt = aw.aw-qt.overrideAttrs (_: {
            makeWrapperArgs = [
              "--suffix"
              "PATH"
              ":"
              (prev.lib.makeBinPath [prev.xdg-utils])
            ];
          });
          inherit (aw) aw-notify aw-server-rust aw-watcher-afk aw-watcher-window;
          activitywatch = prev.callPackage "${prev.path}/pkgs/by-name/ac/activitywatch/package.nix" {
            inherit (final) aw-qt aw-notify aw-server-rust aw-watcher-afk aw-watcher-window;
          };
        })
      ];

      services.caddy.virtualHosts."https://${host}".extraConfig = ''
        reverse_proxy 127.0.0.1:${toString port} {
          header_up Host localhost
        }
      '';
    };

    homeManager = {
      lib,
      pkgs,
      ...
    }: let
      extension = pkgs.nur.repos.meain.firefox-addons.aw-watcher-web.overrideAttrs {
        passthru.addonId = "{ef87d84c-2127-493f-b952-5b4e744245bc}";
      };

      categories = import ./_categories.nix;
      mkJson = (pkgs.formats.json {}).generate;
      categorySets = [
        {
          id = "default";
          inherit categories;
        }
      ];

      pushCategories = pkgs.writeShellApplication {
        name = "activitywatch-categories";
        runtimeInputs = [pkgs.coreutils pkgs.curl];

        text = ''
          api=http://127.0.0.1:${toString port}/api/0/settings

          tries=0
          while ! curl -fsS -o /dev/null "$api"; do
            tries=$((tries + 1))
            if [ "$tries" -ge 60 ]; then
              echo "aw-server did not become ready in 30s" >&2
              exit 1
            fi
            sleep 0.5
          done

          post() {
            curl -fsS -o /dev/null -X POST \
              -H 'Content-Type: application/json' \
              --data-binary "@$1" "$api/$2"
          }

          post ${mkJson "aw-classes.json" categories} classes
          post ${mkJson "aw-category-sets.json" categorySets} category_sets
          post ${mkJson "aw-active-set-ids.json" ["default"]} active_set_ids
        '';
      };
    in {
      programs.zen-browser.globalExtensions = [extension];

      services.activitywatch = {
        enable = true;

        settings = {
          inherit port;

          cors = ["https://${host}"];
        };

        watchers = {
          aw-watcher-window-wayland.package = pkgs.aw-watcher-window-wayland;

          aw-notify.package = pkgs.angeldust-pkgs.aw-notify-rs;
        };
      };

      # INFO: niri (--session) импортирует WAYLAND_DISPLAY в systemd --user и
      #   ждёт завершения импорта ДО sd_notify READY=1, а graphical-session.target
      #   стартует только после READY (niri.service: Type=notify,
      #   Before=graphical-session.target). Иначе watcher поднимался бы раньше
      #   niri и падал с "Failed to connect to wayland display".
      systemd.user.targets.activitywatch = {
        Unit.After = lib.mkForce ["graphical-session.target"];
        Install.WantedBy = lib.mkForce ["graphical-session.target"];
      };

      systemd.user.services.activitywatch-categories = {
        Unit = {
          Description = "Push ActivityWatch category taxonomy into aw-server settings";
          After = ["activitywatch.service"];
          PartOf = ["activitywatch.service"];
          BindsTo = ["activitywatch.target"];
        };

        Service = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = lib.getExe pushCategories;
        };

        Install.WantedBy = ["activitywatch.target"];
      };
    };
  };
}

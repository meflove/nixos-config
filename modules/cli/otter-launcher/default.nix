{
  flake-file.inputs = {
    otter-launcher.url = "github:kuokuo123/otter-launcher";
  };
  flake = _: {
    nixosModules.${baseNameOf ./.} = {
      config,
      lib,
      pkgs,
      ...
    }: let
      term = config.environment.sessionVariables.TERMINAL;

      isNiri = config.hm.programs.niri.enable;
      withFsel = config.hm.programs.fsel.enable;

      niriExec = cmd: "niri msg action spawn-sh -- \"${cmd}\"";
      hyprExec = cmd: "hyprctl dispatch exec \"${cmd}\"";

      desktopApps = pkgs.writeShellApplication {
        name = "otter-desktop-apps";
        text =
          # bash
          ''
            fd="${lib.getExe pkgs.fd}"
            fzf="${lib.getExe pkgs.fzf}"
            awk="${lib.getExe pkgs.gawk}"
            sort="${lib.getExe' pkgs.coreutils "sort"}"
            cut="${lib.getExe' pkgs.coreutils "cut"}"

            usage() {
              printf 'usage: otter-desktop-apps pick [query] | run <query>\n' >&2
              exit 2
            }

            desktop_files() {
              local dir
              for dir in \
                "$HOME/.local/share/applications" \
                "$HOME/.nix-profile/share/applications" \
                /run/current-system/sw/share/applications \
                /etc/profiles/per-user/${lib.userName}/share/applications \
                "$HOME/.local/share/flatpak/exports/share/applications"; do
                [ -d "$dir" ] || continue
                "$fd" --type f --follow '\.desktop$' "$dir" 2>/dev/null
              done
            }

            entries() {
              local files=()
              mapfile -t files < <(desktop_files)
              [ "''${#files[@]}" -gt 0 ] || return 0
              # shellcheck disable=SC2016
              "$awk" '
                function flush() {
                  if (file != "" && name != "" && !hidden && !(name in seen)) {
                    seen[name] = 1
                    print name "\t" file
                  }
                }
                FNR == 1 { flush(); name = ""; hidden = 0; file = FILENAME }
                /^(NoDisplay|Hidden)=true/ { hidden = 1 }
                /^Name=/ && name == "" { sub(/^Name=/, ""); name = $0 }
                END { flush() }
              ' "''${files[@]}" | "$sort"
            }

            pick() {
              local query="''${1-}" selected
              selected="$(entries | "$fzf" --reverse --padding 1,3 --prompt 'Launch Apps: ' \
                --delimiter=$'\t' --with-nth 1 --query "$query")" || true
              [ -n "$selected" ] || return 0
              launch "$(printf '%s\n' "$selected" | "$cut" -f2-)"
            }

            run() {
              local query="''${1-}" list name path
              if [ -z "$query" ]; then
                pick ""
                return 0
              fi
              list="$(entries)"
              # shellcheck disable=SC2016
              name="$(printf '%s\n' "$list" | "$cut" -f1 | "$fzf" --filter="$query" | "$awk" 'NR == 1 { print }')" || true
              # shellcheck disable=SC2016  # $1/$2 в awk, а не в shell
              path="$(printf '%s\n' "$list" | "$awk" -F'\t' -v want="$name" '$1 == want { print $2; exit }')"
              if [ -z "$path" ]; then
                pick "$query"
                return 0
              fi
              launch "$path"
            }

            launch() {
              local selected_path="$1"
              ${
              if isNiri
              then niriExec "gtk-launch $(basename \"$selected_path\")"
              else hyprExec "gtk-launch $(basename \"$selected_path\")"
            }
            }

            case "''${1-}" in
              pick)
                shift
                pick "''${1-}"
                ;;
              run)
                shift
                run "''${1-}"
                ;;
              *) usage ;;
            esac
          '';
      };

      selectionStyle = "inverse";

      imageStyle = "left-png";
      imageLines = 16;

      baseHeight = 17;

      images = {
        left-png = {
          format = "kitty";
          path = ../../../pics/kotost.png;
          width = 24;
          position = "right";
          padding = [0 0 0 1];
        };
        top-png = {
          format = "kitty";
          path = "${../../../pics/kotost.png}";
          width = imageLines;
          position = "top";
          padding = [0 0 1 0];
        };
        none = {path = "";};
      };

      selection =
        if selectionStyle == "inverse"
        then {
          prefix = "  ▌ ";
          inverse = true;
        }
        else {
          # "   " + ESC[31;1m + "> "ansi_to_tui раскрасит)
          prefix = "   [31;1m> ";
          inverse = false;
        };

      otterConfig = {
        general = {
          height =
            baseHeight
            + (
              if imageStyle == "top-png"
              then imageLines
              else 0
            );
          default_module = "app";
          empty_module = "a";
          exec_cmd = "${lib.getExe pkgs.bashNonInteractive} -c";
          vi_mode = false;
          cheatsheet_entry = "?";
          cheatsheet_viewer = "${lib.getExe pkgs.less} -R; ${lib.getExe' pkgs.ncurses "clear"}";
          external_editor = lib.getExe pkgs.editor;
        };

        interface = {
          # header = "  [34m [0m otter-launcher [34m>[0m ";
          header = "$(${lib.getExe config.hm.programs.fastfetch.package} --structure break:colors:break:os:wm:shell:kernel:term:uptime:datetime:break --key-type icon --logo none --pipe false)";
          header_color = "reset";

          padding = [0 1 0 1];

          prompt_sign = "> ";
          prompt_sign_color = "blue";

          suggestion_mode = "list";
          suggestion_position = "bottom";

          placeholder = "";

          separator = true;
          separator_label = " otter ";

          scrollbar = true;

          list_prefix = "     ";
          selection_prefix = selection.prefix;
          selection_prefix_color = "red";
          inverse_selection = selection.inverse;
          prefix_padding = 3;
          prefix_color = "yellow";

          description_color = "reset";
        };

        image = images.${imageStyle};

        modules =
          (
            if withFsel
            then [
              {
                description = "launch apps with fsel";
                prefix = "a";
                cmd = "fsel -vv -r -d -ss \"{}\"";
                with_argument = true;
              }
              {
                description = "launch apps instantly";
                prefix = "app";
                cmd = "fsel -vv -r -d -p \"{}\"";
                with_argument = true;
              }
            ]
            else [
              {
                description = "launch apps with fzf";
                prefix = "a";
                cmd = "${desktopApps}/bin/otter-desktop-apps pick \"{}\"";
                with_argument = true;
              }
              {
                description = "launch apps instantly with fzf";
                prefix = "app";
                cmd = "${desktopApps}/bin/otter-desktop-apps run \"{}\"";
                with_argument = true;
              }
            ]
          )
          ++ [
            {
              description = "search with google";
              prefix = "gg";
              cmd =
                if isNiri
                then niriExec "xdg-open https://www.google.com/search?q={}"
                else hyprExec "xdg-open https://www.google.com/search?q={}";
              with_argument = true;
              url_encode = true;
            }
            {
              description = "launch program in a new terminal";
              prefix = "sh";
              cmd =
                if isNiri
                then niriExec "${term} -e {}"
                else hyprExec "${term} -e {}";
              with_argument = true;
            }
            {
              description = "power menu";
              prefix = "po";
              cmd =
                # bash
                ''
                  power() {
                    case "$1" in
                    logout)
                      session=$(loginctl session-status | head -n 1 | awk '{print $1}')
                      loginctl terminate-session "$session"
                      ;;
                    suspend) loginctl suspend ;;
                    hibernate) loginctl hibernate ;;
                    reboot) loginctl reboot ;;
                    shutdown) loginctl poweroff ;;
                    esac
                  }

                  power "$(printf 'reboot\nshutdown\nlogout\nsuspend\nhibernate\n' | fzf --reverse --no-scrollbar --padding 1,3 --prompt 'Power Menu: ' | tail -1)"
                '';
            }
          ];
      };
    in {
      hm = {
        programs.otter-launcher = {
          enable = true;
          settings = otterConfig;
        };
      };
    };
  };
}

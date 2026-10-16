{
  config,
  lib,
  pkgs,
  host,
  inputs,
  osConfig,
  ...
}: let
  term = osConfig.environment.sessionVariables.TERMINAL;

  umbriel = lib.getExe config.programs.umbriel.package;
  jq = lib.getExe pkgs.jq;

  noctaliaEnabled = config.programs.noctalia.enable or false;
  noctalia = lib.getExe config.programs.noctalia.package;

  esc = lib.escapeShellArg;

  toggleApp = pkg: appId: title:
    lib.getExe (pkgs.writeShellScriptBin "${title}-toggle" ''
      set -u

      if ! ${umbriel} windows --json | ${jq} -e --arg id ${esc appId} 'any(.[]; .app_id == $id)' >/dev/null; then
        exec ${term} --class=${appId} --title=${title} -e sh -c 'sleep 0.02 && ${lib.getExe pkg}'
      fi

      if ${umbriel} focused-window --json | ${jq} -e --arg id ${esc appId} '.app_id == $id' >/dev/null; then
        ${umbriel} msg window-close
      else
        id=$(${umbriel} windows --json | ${jq} -r --arg id ${esc appId} 'first(.[] | select(.app_id == $id)) | .id')
        ${umbriel} msg window-focus "$id"
      fi
    '');

  screenshot =
    pkgs.writeShellScriptBin "umbriel-screenshot" ''
      set -euo pipefail

      grim=${lib.getExe pkgs.grim}
      case "''${1:-region}" in
        screen) $grim ;;
        window)
          geom=$(${umbriel} focused-window --json | ${jq} -r '"\(.x),\(.y) \(.w)x\(.h)"')
          $grim -g "$geom" ;;
        *) $grim -g "$(${lib.getExe pkgs.slurp} ''${SLURP_ARGS:-})" ;;
      esac | ${lib.getExe' pkgs.wl-clipboard "wl-copy"}
    ''
    |> lib.getExe;

  ocr =
    pkgs.writeShellScriptBin "umbriel-ocr" ''
      set -euo pipefail

      tmp=$(mktemp --suffix=.png)
      trap 'rm -f "$tmp"' EXIT

      ${lib.getExe pkgs.grim} -g "$(${lib.getExe pkgs.slurp} ''${SLURP_ARGS:-})" "$tmp"
      ${lib.getExe pkgs.tesseract} -l rus+eng "$tmp" - | ${lib.getExe' pkgs.wl-clipboard "wl-copy"}
    ''
    |> lib.getExe;

  screenshotAction = mode: let
    noctaliaCommand = {
      region = "screenshot-region";
      screen = "screenshot-fullscreen";
      window = "screenshot-window";
    };
  in
    if noctaliaEnabled
    then "spawn ${noctalia} msg ${noctaliaCommand.${mode}}"
    else "spawn ${screenshot} ${mode}";

  workspaceBinds = let
    workspaces = ["COMMUNICATION" "BROWSER" "GAMES" "OBS"];
  in
    lib.listToAttrs
    (lib.concatLists
      (lib.imap1
        (i: name: [
          {
            name = "Mod+${toString i}";
            value = "workspace-switch ${name}";
          }
          {
            name = "Mod+Alt+${toString i}";
            value = "column-move-to-workspace ${name}";
          }
        ])
        workspaces));

  mediaBinds =
    if noctaliaEnabled
    then {
      "XF86AudioMute" = {
        action = "spawn ${noctalia} msg volume-mute";
        allow_when_locked = true;
        repeat = false;
      };
      "XF86AudioMicMute" = {
        action = "spawn ${noctalia} msg mic-mute";
        allow_when_locked = true;
        repeat = false;
      };
      "XF86AudioRaiseVolume" = {
        action = "spawn ${noctalia} msg volume-up";
        allow_when_locked = true;
      };
      "XF86AudioLowerVolume" = {
        action = "spawn ${noctalia} msg volume-down";
        allow_when_locked = true;
      };
    }
    else {
      "XF86AudioMute" = "spawn wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
      "XF86AudioMicMute" = "spawn wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
      "XF86AudioRaiseVolume" = "spawn wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+";
      "XF86AudioLowerVolume" = "spawn wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%-";
    };
in
  workspaceBinds
  // mediaBinds
  // {
    # Essentials
    "Mod+T" = {
      action = "spawn ${term}";
      repeat = false;
    };
    "Mod+Return" = {
      action = "spawn ${term}";
      repeat = false;
    };

    # Actions
    "Mod+Space" = {
      action =
        if noctaliaEnabled
        then "spawn ${noctalia} msg panel-toggle launcher"
        else "spawn ${lib.getExe inputs.otter-launcher.packages.${host.system}.default}";
      repeat = false;
    };
    "Mod+V" = {
      action =
        if noctaliaEnabled
        then "spawn ${noctalia} msg panel-toggle clipboard"
        else "spawn ${toggleApp config.services.clipse.package "com.free.clipse" "clipse"}";
      repeat = false;
    };
    "Mod+G" = {
      action = "spawn ${toggleApp pkgs.nasctui "com.free.nasctui" "nasctui"}";
      repeat = false;
    };
    "Mod+Escape" = {
      action =
        if noctaliaEnabled
        then "spawn ${noctalia} msg panel-toggle session"
        else "session-quit";
      repeat = false;
    };
    "Mod+Ctrl+L" = {
      action =
        if noctaliaEnabled
        then "spawn ${noctalia} msg session lock"
        else "spawn ${lib.getExe pkgs.hyprlock} --grace 0";
      repeat = false;
    };

    # Screenshots
    "Print" = {
      action = screenshotAction "region";
      repeat = false;
    };
    "Shift+Print" = {
      action = screenshotAction "screen";
      repeat = false;
    };
    "Alt+Print" = {
      action = screenshotAction "window";
      repeat = false;
    };
    "Mod+Ctrl+T" = {
      action = "spawn ${ocr}";
      repeat = false;
    };
    "Mod+Ctrl+C" = {
      action = "spawn ${lib.getExe pkgs.hyprpicker} -ar";
      repeat = false;
    };

    # Window management
    "Mod+Q" = {
      action = "window-close";
      repeat = false;
    };
    "Mod+O" = {
      action = "overview-toggle";
      repeat = false;
    };

    "Mod+Left" = "window-focus-left";
    "Mod+Down" = "window-focus-down";
    "Mod+Up" = "window-focus-up";
    "Mod+Right" = "window-focus-right";
    "Mod+H" = "window-focus-left";
    "Mod+J" = "window-focus-down";
    "Mod+K" = "window-focus-up";
    "Mod+L" = "window-focus-right";

    # Window arrangement
    "Mod+Shift+Left" = "column-move-left";
    "Mod+Shift+Down" = "window-move-down";
    "Mod+Shift+Up" = "window-move-up";
    "Mod+Shift+Right" = "column-move-right";
    "Mod+Shift+H" = "column-move-left";
    "Mod+Shift+J" = "window-move-down";
    "Mod+Shift+K" = "window-move-up";
    "Mod+Shift+L" = "column-move-right";

    "Mod+Alt+Space" = {
      action = "window-toggle-floating";
      repeat = false;
    };
    "Mod+F" = {
      action = "window-toggle-fullscreen";
      repeat = false;
    };
    "Mod+D" = {
      action = "window-toggle-maximize";
      repeat = false;
    };

    # Column/window width
    "Mod+S" = {
      action = "window-cycle-primary-extent";
      repeat = false;
    };
    "Mod+Minus" = "window-modify-primary-extent -0.1";
    "Mod+Equal" = "window-modify-primary-extent 0.1";

    # Consume/expel windows
    "Mod+Comma" = {
      action = "window-consume-or-expel-left";
      repeat = false;
    };
    "Mod+Period" = {
      action = "window-consume-or-expel-right";
      repeat = false;
    };

    # Workspace navigation
    "Mod+WheelUp" = {
      action = "workspace-previous";
      cooldown_ms = 150;
    };
    "Mod+WheelDown" = {
      action = "workspace-next";
      cooldown_ms = 150;
    };
    "Mod+Ctrl+BracketLeft" = "workspace-previous";
    "Mod+Ctrl+BracketRight" = "workspace-next";

    # Workspace management
    "Mod+Ctrl+Shift+Left" = "window-move-to-workspace-previous";
    "Mod+Ctrl+Shift+Right" = "window-move-to-workspace-next";

    "Alt+Tab" = "window-focus-last";

    # Apps
    "Mod+W" = "spawn ${lib.getExe config.programs.zen-browser.package}";
    "Mod+Ctrl+V" = "spawn ${lib.getExe pkgs.pwvucontrol}";
    "Mod+Shift+T" = "spawn ${lib.getExe inputs.ayugram-desktop.packages.${host.system}.default}";
    "Mod+Shift+D" = "spawn equibop";
    "Super+Ctrl+D" = {
      action = "spawn ${noctalia} msg plugin alok-debnath/shelf:service all toggle";
      repeat = false;
    };

    # Help
    "Mod+Shift+Slash" = {
      action = "cheatsheet-toggle";
      repeat = false;
    };
  }

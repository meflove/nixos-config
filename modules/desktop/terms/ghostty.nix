_: {
  flake-file.inputs = {
    ghostty.url = "github:ghostty-org/ghostty";
  };

  angl.desktop.terms.ghostty = {
    homeManager = {
      config,
      lib,
      pkgs,
      host,
      inputs,
      ...
    }: let
      cursorSmear =
        pkgs.fetchurl
        {
          url = "https://raw.githubusercontent.com/KroneCorylus/ghostty-shader-playground/refs/heads/main/public/shaders/cursor_smear.glsl";
          sha256 = "sha256-+5jUoSYIv3YJ/1ge7Bj49+ZVtz890cYvUng33UgGakM=";
        };
    in {
      programs.ghostty = {
        enable = true;
        package = inputs.ghostty.packages.${host.system}.ghostty;
        systemd.enable = true;
        installBatSyntax = true;
        installVimSyntax = true;

        settings = {
          theme = "stylix";
          custom-shader = [
            "${cursorSmear}"
          ];

          window-theme = "ghostty";
          # inline config for testing :)
          config-file = "?inline";

          gtk-titlebar = false;
          confirm-close-surface = false;

          clipboard-read = "allow";
          clipboard-write = "allow";

          app-notifications = true;
          notify-on-command-finish = "unfocused";
          notify-on-command-finish-action = "bell,notify";
          notify-on-command-finish-after = "1m";

          cursor-style = "block";
          cursor-style-blink = false;
          mouse-scroll-multiplier = "0.5";
          shell-integration-features = true;
          copy-on-select = "both";

          font-family = lib.mkForce config.stylix.fonts.monospace.name;
          font-style = "Medium";
          font-style-italic = "Medium Italic";

          link-url = true;
          link-previews = true;

          window-padding-x = 9;
          window-padding-y = 9;

          command = lib.getExe config.programs.fish.package;
        };
      };
    };
  };
}

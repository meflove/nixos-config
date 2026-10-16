_: {
  angl.desktop.xdg = {
    nixos = {
      config,
      lib,
      pkgs,
      host,
      ...
    }: {
      environment = {
        sessionVariables.TERMINAL =
          if host.term == "ghostty"
          then (lib.getExe config.hm.programs.ghostty.package)
          else (lib.getExe config.hm.programs.kitty.package);

        systemPackages = lib.attrValues {
          inherit
            (pkgs)
            xdg-utils
            ;
        };
      };

      xdg = {
        portal = {
          enable = true;
          xdgOpenUsePortal = true;

          config.common."org.freedesktop.impl.portal.Secret" =
            lib.mkForce "oo7-portal;gnome-keyring;";
        };
      };
    };

    homeManager = {
      config,
      lib,
      pkgs,
      ...
    }: {
      home.preferXdgDirectories = true;

      xdg = {
        enable = true;
        mime.enable = true;

        userDirs = {
          enable = true;
          createDirectories = true;
        };

        terminal-exec = {
          enable = true;
          package = pkgs.xdg-terminal-exec;

          settings = {
            default = [
              "ghostty.desktop"
              "kitty.desktop"
            ];
          };
        };

        mimeApps = {
          enable = true;

          associations.added = config.xdg.mimeApps.defaultApplications;
          defaultApplications = let
            mkMime = assocs:
              assocs
              |> (lib.mapAttrsToList (
                prog:
                  map (type: {
                    "${type}" = prog;
                  })
              ))
              |> lib.flatten
              |> lib.zipAttrs;
          in
            mkMime {
              "mpv.desktop" = [
                "audio/*"
                "video/*"
              ];
              "imv-dir.desktop" = [
                "image/*"
                "image/gif"
                "image/jpeg"
                "image/png"
                "image/webp"
              ];

              "yazi.desktop" = [
                "inode/directory"
              ];

              "nvimWrap.desktop" = [
                "text/plain"
                "text/markdown"
                "text/x-toml"
                "application/x-wine-extension-ini"
              ];

              "com.ayugram.desktop.desktop" = [
                "x-scheme-handler/tg"
                "x-scheme-handler/tonsite"
              ];

              "discord.desktop" = [
                "x-scheme-handler/discord"
              ];
            };
        };
      };
    };
  };
}

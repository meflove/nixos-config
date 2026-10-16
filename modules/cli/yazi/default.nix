_: {
  flake-file.inputs = {
    yazi.url = "github:sxyazi/yazi";
  };
  angl.cli.yazi = {
    homeManager = {
      config,
      lib,
      pkgs,
      host,
      osConfig,
      ...
    }: {
      home.packages = lib.attrValues {
        inherit
          (pkgs)
          djvulibre
          ffmpegthumbnailer
          glow
          imagemagick
          jq
          p7zip-rar
          transmission_4
          wl-clipboard
          ouch
          ;
      };

      programs.yazi =
        {
          enable = true;
          package = pkgs.yazi;
        }
        // (import ./settings/_main.nix {
          inherit
            pkgs
            lib
            config
            osConfig
            ;
          inherit
            (host)
            flakeDir
            ;
        });

      xdg.mimeApps = {
        defaultApplications = {
          "inode/directory" = ["yazi.desktop"];
          "inode/mount-point" = ["yazi.desktop"];
        };
      };
    };
  };
}

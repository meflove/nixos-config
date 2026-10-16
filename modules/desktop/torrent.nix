_: {
  angl.desktop.torrent = {
    nixos = {
      config,
      pkgs,
      user,
      ...
    }: {
      services = {
        caddy = {
          virtualHosts = {
            "https://torrent.home.arpa".extraConfig = "reverse_proxy 127.0.0.1:${toString config.services.transmission.settings.rpc-port}";
          };
        };

        transmission = {
          enable = true;
          package = pkgs.transmission_4;
          webHome = pkgs.runCommandLocal "flood-for-transmission-web" {} ''
            mkdir -p $out
            cp -r ${pkgs.flood-for-transmission}/. $out
            cp ${pkgs.flood-for-transmission}/config.json.defaults $out/config.json
          '';

          performanceNetParameters = true;
          openPeerPorts = true;
          openRPCPort = true;

          home = "/home/${user.userName}/Torrents";
          downloadDirPermissions = "777";

          settings = {
            rpc-host-whitelist = "torrent.home.arpa";
            watch-dir-enabled = true;
            trash-original-torrent-files = true;

            download-dir = "${config.services.transmission.home}";
            watch-dir = "${config.services.transmission.home}/torrent_files";
          };
        };
      };

      users.users.${user.userName}.extraGroups = [
        # torrent
        config.services.transmission.group
      ];
    };
  };
}

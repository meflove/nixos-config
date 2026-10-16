{
  angl.development.podman = {
    nixos = {
      lib,
      pkgs,
      user,
      ...
    }: {
      users.users = {
        ${user.userName} = {
          extraGroups = [
            "docker"
            "podman"
          ];
        };
      };

      networking.nftables.firewall = {
        zones.container.interfaces = ["podman0"];

        rules = {
          container-dns = {
            from = ["container"];
            to = ["fw"];
            allowedTCPPorts = [53];
            allowedUDPPorts = [53];
          };
          container-outgoing = {
            from = ["container"];
            to = ["uplink"];
            verdict = "accept";
          };
        };
      };

      virtualisation = {
        podman = {
          enable = true;
          dockerCompat = true;
          dockerSocket.enable = true;

          autoPrune = {
            enable = true;
            flags = [
              "--all"
              "--volumes"
            ];
          };

          defaultNetwork.settings.dns_enabled = true;

          extraPackages = lib.attrValues {
            inherit
              (pkgs)
              podman-compose
              podman-tui
              ;
          };
        };
      };

      hardware.nvidia-container-toolkit = {
        enable = true;
      };

      environment = {
        variables.DBX_CONTAINER_MANAGER = "podman";
      };
    };
  };
}

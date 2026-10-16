{angl, ...}: {
  den.hosts.nixos-pc = {
    system = "x86_64-linux";
    class = "nixos";

    hostName = "nixos-pc";
    flakeDir = "/home/angeldust/.config/nixos-config";
    hostId = "78172da6";
    stateVersion = "26.05";

    term = "ghostty";

    monitors = [
      {
        name = "DP-1";
        vrr = false;
        mode = {
          width = 2560;
          height = 1440;
          refresh = 143.972;
        };
        position = [1920 0];
        scale = 1;
        primary = true;
        hdr = true;
        bitdepth = 10;
      }
      {
        name = "HDMI-A-1";
        vrr = false;
        mode = {
          width = 1920;
          height = 1080;
          refresh = 60.0;
        };
        position = [0 360];
        scale = 1;
      }
    ];

    drives = {
      main = "/dev/disk/by-id/nvme-Samsung_SSD_980_1TB_S649NL0W301613B";
      zfs = "/dev/disk/by-id/nvme-INTEL_SSDPEKKW128G8_BTHH82310Z37128A";
    };

    users.angeldust = {
      classes = ["homeManager"];
    };
  };

  angl = {
    hosts.nixos-pc = {
      includes = [
        # Boot
        angl.boot.kernel-optimizations
        angl.boot.secureboot
        angl.boot.bootvine

        # Hardware
        angl.hardware.bluetooth
        angl.hardware.btrfs
        angl.hardware.iphone
        angl.hardware.mouse
        angl.hardware.nvidia
        angl.hardware.openrgb
        angl.hardware.sound
        angl.hardware.zfs

        # Networking
        angl.networking.caddy
        angl.networking.firewall
        angl.networking.network-core
        angl.networking.network-tools
        angl.networking.vpn
        angl.networking.zapret

        # Core
        angl.core.debloat
        angl.core.easyeffects
        angl.core.nix-config
        angl.core.secrets.nix-secrets
        angl.core.oom-killer
        angl.core.security
        angl.core.secrets.sops-nix
        angl.core.ssh-gpg
        angl.core.system-optimizations
        angl.core.time-locale
        angl.core.usb
        angl.core.users

        # Cli
        angl.cli.atuin
        angl.cli.cli-basic-stuff
        angl.cli.fastfetch
        angl.cli.fsel
        angl.cli.nix-cli
        angl.cli.shells.fish
        angl.cli.shells.nushell
        angl.cli.yazi
        angl.cli.zellij

        # Desktop
        angl.desktop.activity-watch
        angl.desktop.communication
        angl.desktop.communication.nixcord
        angl.desktop.flatpak
        angl.desktop.gaming
        angl.desktop.icloud-keychain
        angl.desktop.media-tools
        angl.desktop.music
        angl.desktop.pipewire-soundpad
        angl.desktop.productivity
        angl.desktop.terms.ghostty
        angl.desktop.terms.kitty
        angl.desktop.theming
        angl.desktop.torrent
        angl.desktop.wm.umbriel
        angl.desktop.xdg

        # Development
        angl.development.ai.claude
        angl.development.ai.opencode
        angl.development.ai.openclaw
        angl.development.database
        angl.development.direnv
        angl.development.editor
        angl.development.podman
        angl.development.vcs.git
        angl.development.vcs.jujutsu
        angl.development.vcs.tangled
        angl.development.virt-manager
      ];

      nixos = {
        lib,
        host,
        inputs,
        self,
        ...
      }: {
        networking.hostId = host.hostId;
        system = {inherit (host) stateVersion;};

        imports = [
          (lib.mkAliasOptionModule ["nix-secrets"] ["security" "nix-secrets"])
          (lib.mkAliasOptionModule ["hm"] ["home-manager" "users" "angeldust"])

          inputs.sops-nix.nixosModules.sops
          inputs.nix-secrets.nixosModules.default

          inputs.chaotic.nixosModules.default
          inputs.angeldust-nix-packages.nixosModules.default

          inputs.stylix.nixosModules.default
        ];

        home-manager = {
          useGlobalPkgs = true;
          useUserPackages = true;
          backupFileExtension = "hm.bak";
          extraSpecialArgs = {
            inherit self inputs;
          };
        };
      };
    };

    users.angeldust = {
      homeManager = {
        host,
        inputs,
        ...
      }: {
        imports = [
          # common
          inputs.sops-nix.homeModules.sops
          inputs.nix-secrets.homeManagerModules.default

          inputs.chaotic.homeManagerModules.default

          inputs.angeldust-nix-packages.homeModules.default
        ];

        home = {
          inherit (host) stateVersion;
        };
      };
    };
  };
}

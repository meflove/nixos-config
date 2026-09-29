{
  flake = _: {
    nixosModules.${baseNameOf ./.} = _: {
      services.earlyoom = {
        enable = true;
        enableNotifications = true;

        freeMemThreshold = 10;
        freeSwapThreshold = 15;

        extraArgs = [
          "--avoid"
          "^(systemd|niri|dbus-broker|dbus-daemon|sshd|fish|nushell|zellij|ghostty|.ghostty-wrapped|kitty|.kitty-wrapped|nix|nixos|nix-daemon|nixd-attrset-av|nom|gpg-agent)$"
          "--prefer"
          "^(chrome|chromium|firefox|Web Content|Isolated Web Co|steamwebhelper)$"
        ];
      };

      systemd.services.nix-daemon.serviceConfig.OOMScoreAdjust = 0;
    };
  };
}

{
  angl.networking.network-tools = {
    nixos = {
      lib,
      pkgs,
      user,
      ...
    }: {
      environment.systemPackages = lib.attrValues {
        inherit
          (pkgs)
          curl
          dig
          wget
          nmap
          httpie
          xh
          mtr
          net-tools
          wireshark
          postman
          ;
      };

      users.users = {
        ${user.userName} = {
          extraGroups = [
            "wireshark"
          ];
        };
      };

      programs = {
        wireshark = {
          enable = true;
          dumpcap.enable = true;
          usbmon.enable = true;
        };
      };
    };
  };
}

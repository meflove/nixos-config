{
  flake-file.inputs = {
    nnf.url = "github:thelegy/nixos-nftables-firewall";
  };

  angl.networking.firewall = {
    nixos = {inputs, ...}: {
      imports = [inputs.nnf.nixosModules.default];

      networking = {
        firewall.checkReversePath = true;
        nftables = {
          enable = true;
          flushRuleset = false;

          firewall = {
            enable = true;
            snippets.nnf-common.enable = true;

            zones = {
              uplink = {
                interfaces = [
                  "lan0"
                  "wlan0"
                ];
              };

              local = {
                parent = "uplink";
                ipv4Addresses = ["192.168.1.0/24"];
              };

              # for ethernet connections only
              private = {
                interfaces = [
                  "lan0"
                ];
              };
            };

            rules = {
              private-postgresql = {
                from = "all";
                to = ["private"];
                allowedTCPPorts = [47950];
              };

              private-ssh = {
                from = "all";
                to = ["private"];
                allowedTCPPorts = [2222];
              };

              private-webserver-dev = {
                from = ["local"];
                to = ["fw"];
                allowedTCPPorts = [8080];
              };

              caddy-http = {
                from = ["local"];
                to = ["fw"];
                allowedTCPPorts = [80];
              };

              caddy-https = {
                from = ["local"];
                to = ["fw"];
                allowedTCPPorts = [443];
                allowedUDPPorts = [443];
              };

              private-wake-on-lan = {
                from = "all";
                to = ["private"];
                allowedUDPPorts = [9];
              };

              private-fastapi = {
                from = "all";
                to = ["fw"];
                allowedTCPPorts = [8000];
              };
              private-zellij = {
                from = "all";
                to = ["fw"];
                allowedTCPPorts = [8082];
                allowedUDPPorts = [8082];
              };

              private-outgoing = {
                from = ["private"];
                to = ["uplink"];
                verdict = "accept";
              };

              ban = {
                from = ["banned"];
                to = "all";
                ruleType = "ban";
                extraLines = [
                  "counter drop"
                ];
              };
            };
          };
        };
      };
    };
  };
}

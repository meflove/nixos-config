{
  lib,
  den,
  inputs,
  ...
}: {
  den = {
    classes = {
      disko = {};
      diskoUSB = {};
    };

    policies = {
      # Host scope: the host's `disko` class reaches the nixos class through the
      # flake output, so `nixos switch` and the `disko` CLI share one definition.
      disko-to-nixos = {host, ...}: [
        (den.lib.policy.include {
          nixos = {self, ...}: {
            imports = [
              inputs.disko.nixosModules.default
              self.diskoConfigurations.${host.hostName}
            ];
          };
        })
      ];

      # flake-system scope: gather every host's `disko` class into the flake
      # output. The route has to run here — only this scope reaches the `flake`
      # class bucket, and the content itself lives in descendant host scopes
      # (`collectSubtree`). Routing from the host scope silently drops it.
      disko-to-flake = {system, ...}: let
        hosts = den.hosts.${system} or {};
      in
        lib.concatMap (host: [
          (den.lib.policy.route {
            fromClass = "disko";
            intoClass = "flake";
            path = [
              "flake"
              "diskoConfigurations"
              host.hostName
            ];
            collectSubtree = true;
            adaptArgs = {config, ...}: config.allModuleArgs;
          })
        ]) (lib.attrValues hosts);

      disko-other-to-flake = _: [
        (den.lib.policy.route {
          fromClass = "diskoUSB";
          intoClass = "flake";
          path = [
            "flake"
            "diskoConfigurations"
          ];
        })
      ];
    };

    schema = {
      host.includes = [
        den.policies.disko-to-nixos
      ];

      flake-system.includes = [
        den.policies.disko-other-to-flake
        den.policies.disko-to-flake
      ];
    };
  };
}

{
  angl,
  den,
  ...
}: {
  den = {
    classes = {
      apps = {};
      devshell = {};
      files = {};
      packages = {};
      treefmt = {};
    };

    policies = {
      apps-to-flake-parts = _: [
        (den.lib.policy.route {
          fromClass = "apps";
          intoClass = "flake-parts";
          path = ["apps"];
          adaptArgs = {config, ...}: config.allModuleArgs;
        })
      ];

      files-to-flake-parts = _: [
        (den.lib.policy.route {
          fromClass = "files";
          intoClass = "flake-parts";
          path = ["files"];
          adaptArgs = {config, ...}: config.allModuleArgs;
        })
      ];

      root-to-flake-parts = _: [
        (den.lib.policy.route {
          fromClass = "root";
          intoClass = "flake-parts";
          path = [];
          adaptArgs = {config, ...}: config.allModuleArgs;
        })
      ];

      treefmt-to-flake-parts = _: [
        (den.lib.policy.route {
          fromClass = "treefmt";
          intoClass = "flake-parts";
          path = ["treefmt"];
          adaptArgs = {config, ...}: config.allModuleArgs;
        })
      ];
    };

    schema.flake-parts = {
      includes = [
        den.policies.apps-to-flake-parts
        den.policies.files-to-flake-parts
        den.policies.packages-to-flake-parts
        den.policies.root-to-flake-parts
        den.policies.treefmt-to-flake-parts
        angl.flake-parts.default
      ];

      excludes = [
        den.policies.packages-to-flake
      ];
    };
  };
}

{
  lib,
  den,
  ...
}: {
  den = {
    classes = {
      homeManagerDarwin = {};
      homeManagerNixos = {};
      homeManagerOS = {};
      homeManagerStandalone = {};
    };

    policies = {
      homeManagerDarwin = {host, ...}:
        lib.optional (host.class == "darwin") (
          den.lib.policy.route {
            fromClass = "homeManagerDarwin";
            intoClass = "homeManager";
            path = [];
          }
        );

      homeManagerNixos = {host, ...}:
        lib.optional (host.class == "nixos") (
          den.lib.policy.route {
            fromClass = "homeManagerNixos";
            intoClass = "homeManager";
            path = [];
          }
        );

      homeManagerOS = {host, ...}:
        lib.optional (host.class == "nixos" || host.class == "darwin") (
          den.lib.policy.route {
            fromClass = "homeManagerOS";
            intoClass = "homeManager";
            path = [];
          }
        );

      homeManagerStandalone = {home, ...}:
        lib.optional (home.class == "homeManager") (
          den.lib.policy.route {
            fromClass = "homeManagerStandalone";
            intoClass = "homeManager";
            path = [];
          }
        );
    };

    schema.user.includes = [
      den.policies.homeManagerDarwin
      den.policies.homeManagerNixos
      den.policies.homeManagerOS
      den.policies.homeManagerStandalone
    ];
  };
}

{inputs, ...}: {
  angl.flake-parts.default = {
    root = {system, ...}: {
      # INFO: config and overlay stack live in parts/_lib.nix, shared with the
      # NixOS host pkgs. only the per-flake extras are added here.
      _module.args.pkgs = (import ./_lib.nix).mkPkgs {
        inherit inputs system;
      };
    };
  };

  # per-system addon sets (attrset values, so legacyPackages not packages),
  # consumed by modules as self'.legacyPackages.*
  perSystem = {inputs', ...}: {
    packages.angeldust-nvimWrap = inputs'.angeldust-nvimWrap.packages.default;
  };
}

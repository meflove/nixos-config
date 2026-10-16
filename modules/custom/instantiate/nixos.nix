{
  inputs,
  self,
  ...
}: {
  den.schema.host = {
    lib,
    host,
    ...
  }: {
    config.instantiate = lib.mkMerge [
      (lib.mkIf (host.class == "nixos") (
        {modules}:
          inputs.nixpkgs.lib.nixosSystem {
            inherit modules;

            # INFO: pkgs is built here (with the project overlays) instead of
            # via the `nixpkgs.overlays` module option, so modules that read
            # `pkgs` at eval time do not create a cycle. The config and overlay
            # stack live in parts/_lib.nix, shared with flake-parts pkgs.
            pkgs = (import ../../parts/_lib.nix).mkPkgs {
              inherit inputs;
              inherit (host) system;
            };

            specialArgs = {
              inherit self inputs;
              lib = lib.extend (import ./_lib.nix inputs);
            };
          }
      ))
    ];
  };
}

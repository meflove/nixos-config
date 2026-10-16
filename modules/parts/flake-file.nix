_: {
  flake-file.inputs = {
    flake-file.url = "github:denful/flake-file";
  };

  flake-file = {
    description = "My NixOS configuration managed with flake-parts";

    outputs =
      # nix
      ''
        inputs:
        inputs.flake-parts.lib.mkFlake
          {
            inherit inputs;
          }
          (
            inputs.import-tree [
              ./configurations
              ./files
              ./modules
              ./shells
            ]
          )
      '';

    auto-follow.enable = true;
  };
}

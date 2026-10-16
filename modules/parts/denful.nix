{
  den,
  inputs,
  ...
}: {
  _module.args = {
    __findFile = den.lib.__findFile;
  };

  flake-file.inputs = {
    den.url = "github:denful/den";

    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:denful/import-tree";

    pkgs-by-name-for-flake-parts.url = "github:drupol/pkgs-by-name-for-flake-parts";
    pkgs-by-name.url = "github:drupol/pkgs-by-name-for-flake-parts";
  };

  imports = [
    (inputs.den.namespace "angl" true)
    inputs.den.flakeModules.default
    inputs.flake-file.flakeModules.default
    inputs.flake-parts.flakeModules.bundlers
    inputs.flake-parts.flakeModules.modules
  ];

  den.default = {
    includes = [
      # http://den.denful.dev/reference/batteries
      den.batteries.define-user
      den.batteries.host-aspects
      den.batteries.hostname
      den.batteries.inputs'
      den.batteries.primary-user
      den.batteries.self'
    ];
  };

  debug = true;
}

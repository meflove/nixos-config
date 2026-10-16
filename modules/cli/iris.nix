_: {
  flake-file.inputs = {
    iris.url = "github:versenilvis/iris";
  };
  angl.cli.iris = {
    homeManager = {
      lib,
      pkgs,
      ...
    }: {
      home.packages = lib.attrValues {
        inherit
          (pkgs)
          iris
          ;
      };
    };
  };
}

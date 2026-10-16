{
  angl.development.database = {
    homeManager = {
      lib,
      pkgs,
      ...
    }: {
      home.packages = lib.attrValues {
        inherit
          (pkgs)
          dbeaver-bin
          sqlite
          postgresql
          ;
      };
    };
  };
}

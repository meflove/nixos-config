{
  flake-file.inputs = {
    tangled-cli = {
      url = "git+https://tangled.org/did:plc:g5uweck3xar3m745g43giuhr";
    };
  };

  angl.development.vcs.tangled = {
    homeManager = {
      lib,
      host,
      inputs,
      ...
    }: {
      home.packages = let
        tangled-cli = inputs.tangled-cli.packages.${host.system}.default;
      in
        lib.attrValues {
          inherit
            tangled-cli
            ;
        };
    };
  };
}

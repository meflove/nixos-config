{
  flake-file.inputs = {
    tangled-cli.url = "git+https://tangled.org/did:plc:g5uweck3xar3m745g43giuhr";
  };
  flake = _: {
    nixosModules.${baseNameOf ./.} = {
      lib,
      inputs,
      ...
    }: {
      hm.home.packages = [
        inputs.tangled-cli.packages.${lib.hostPlatform}.default
      ];
    };
  };
}

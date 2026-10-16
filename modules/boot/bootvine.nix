{
  flake-file.inputs = {
    bootvine.url = "git+https://codeberg.org/wvhulle/bootvine";
  };

  angl.boot.bootvine = {
    nixos = {inputs, ...}: {
      imports = [inputs.bootvine.nixosModules.default];

      services.bootvine.enable = true;
    };
  };
}

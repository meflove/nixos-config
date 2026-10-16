_: let
  jamoPreset = import ./_jamo_preset.nix;
  inputPreset = import ./_input_preset.nix;
in {
  angl.core.easyeffects = {
    nixos = {
      programs = {
        dconf.enable = true;
      };
    };

    homeManager = {
      services.easyeffects = {
        enable = true;

        extraPresets = {
          jamo = jamoPreset;
          micro = inputPreset;
        };
      };

      home = {
        file = {
          ".local/share/easyeffects/irs/accudio48khz.irs".source = ./accudio48khz.irs;
        };
      };
    };
  };
}

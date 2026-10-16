_: {
  angl.cli.clipse = {
    homeManager = {pkgs, ...}: {
      services.clipse = {
        enable = true;
        package = pkgs.angeldust-pkgs.clipse;

        settings = {
          maxHistory = 5000;
          imageDisplay.type = "kitty";
        };
      };
    };
  };
}

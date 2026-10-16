_: let
  cacheDir = "/var/cache/ccache";
  ccacheConfig = ''
    export CCACHE_DIR="${cacheDir}"
    export CCACHE_COMPRESS=1
    export CCACHE_UMASK=000
    export CCACHE_SLOPPINESS=random_seed
    export CCACHE_MAXSIZE=50G
  '';
in {
  angl.core.ccache = {
    meta = {inherit cacheDir ccacheConfig;};

    nixos = {lib, ...}: {
      environment.sessionVariables.CCACHE_DIR = cacheDir;

      programs.ccache = {
        enable = true;
        group = "root";
        inherit cacheDir;
      };

      systemd.tmpfiles.rules = lib.mkBefore [
        "d ${cacheDir} 0777 root root -"
      ];

      nix.settings.extra-sandbox-paths = [cacheDir];
    };
  };
}

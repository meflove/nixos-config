{
  flake = _: {
    nixosModules.${baseNameOf ./.} = {
      config,
      pkgs,
      ...
    }: {
      services = {
        ollama = {
          enable = true;
          package = pkgs.ollama-cuda;

          environmentVariables = {
            OLLAMA_KEEP_ALIVE = "30";
          };

          loadModels = [
            "llava:13b"
          ];
        };

        open-webui.enable = true;

        caddy.virtualHosts."https://open-webui.home.arpa".extraConfig = "reverse_proxy 127.0.0.1:${toString config.services.open-webui.port}";
      };
    };
  };
}

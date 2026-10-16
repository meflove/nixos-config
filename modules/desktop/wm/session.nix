{
  angl.desktop.wm.session = {
    homeManager = {
      config,
      lib,
      pkgs,
      osConfig,
      ...
    }: let
      niriEnabled = osConfig.programs.niri.enable or false;
      hyprlandEnabled = osConfig.programs.hyprland.enable or false;

      noctaliaEnabled = config.programs.noctalia.enable or false;

      display = status:
        if niriEnabled
        then "${lib.getExe config.programs.niri.package} msg action power-${status}-monitors"
        else "${lib.getExe' pkgs.hyprland "hyprctl"} dispatch dpms ${status}";

      lock =
        if noctaliaEnabled
        then "${lib.getExe config.programs.noctalia.package} msg session lock"
        else "${lib.getExe pkgs.hyprlock} --grace 0";

      notify = "${lib.getExe' pkgs.libnotify "notify-send"} -i dialog-information -u normal 'LOCK' 'Locking in 1 minute' -t 60000";

      openrgbEnabled = osConfig.services.hardware.openrgb.enable or false;
      openrgb = lib.getExe osConfig.services.hardware.openrgb.package;

      keyboardOn = "${openrgb} --noautoconnect -d ZET -m Vortex -s 0";
      keyboardOff = "${openrgb} --noautoconnect -d ZET -m Off";

      caseOn = "${openrgb} --noautoconnect -d MSI -z 1 -sz 30 -z 2 -sz 30 -m \"Rainbow wave\" -b 100";
      caseOff = lib.concatStringsSep "; " [
        "${openrgb} --noautoconnect -d MSI -z 1 -sz 30 -m Static -c 000000 -b 100"
        "${openrgb} --noautoconnect -d MSI -z 2 -sz 30 -m Static -c 000000 -b 100"
      ];

      rgbOff = lib.concatLists (lib.optional openrgbEnabled [keyboardOff caseOff]);
      rgbOn = lib.concatLists (lib.optional openrgbEnabled [keyboardOn caseOn]);

      withDisplay = status: extra: lib.concatStringsSep "; " ([(display status)] ++ extra);
    in {
      services.swayidle = lib.mkIf (niriEnabled || hyprlandEnabled) {
        enable = true;

        extraArgs = [
          "-d"
        ];

        timeouts = [
          {
            timeout = 9 * 60; # in seconds
            command = notify;
          }
          {
            timeout = 10 * 60;
            command = lock;
          }
          {
            timeout = 15 * 60;
            command = withDisplay "off" rgbOff;
            resumeCommand = withDisplay "on" rgbOn;
          }
        ];

        events = {
          before-sleep = lib.concatStringsSep "; " [(display "off") lock];
          after-resume = display "on";
          lock = lib.concatStringsSep "; " [(display "off") lock];
          unlock = display "on";
        };
      };
    };
  };
}

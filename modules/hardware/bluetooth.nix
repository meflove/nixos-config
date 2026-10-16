_: {
  angl.hardware.bluetooth = {
    nixos = {
      lib,
      pkgs,
      ...
    }: {
      hardware = {
        enableRedistributableFirmware = true;
        # WARN: не включать hardware.enableAllHardware — это профиль установочного
        # ISO: он кладёт ~95 root-модулей в initrd, включая sata_inic162x, который
        # удалён из ядра 7.3.x, и makeModulesClosure падает с
        # "modprobe: FATAL: Module sata_inic162x not found".
        # Bluetooth (Intel AX210) от него не зависит: прошивка intel/ibt-0040-*
        # приходит из linux-firmware через enableRedistributableFirmware, а
        # btusb/btintel грузятся udev'ом в stage 2 из полного дерева модулей.

        bluetooth = {
          enable = true;
          powerOnBoot = true;

          settings = {
            General = {
              Experimental = true;
              KernelExperimental = "6fbaf188-05e0-496a-9885-d6ddfdb4e03e";
            };
          };
        };
      };

      environment.systemPackages = lib.attrValues {
        inherit
          (pkgs)
          bluetui
          bluez-experimental
          ;
      };
    };
  };
}

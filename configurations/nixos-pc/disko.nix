_: {
  # INFO:
  # disko as a host class (reference style): this file is a flake-parts module
  # auto-imported by import-tree, not a bare function.
  angl.hosts.nixos-pc.disko = {host, ...}: {
    disko.devices = {
      disk = {
        # BTRFS
        main = {
          type = "disk";
          device = host.drives.main;
          content = {
            type = "gpt";
            partitions = {
              ESP = {
                size = "1G";
                type = "EF00";
                content = {
                  type = "filesystem";
                  format = "vfat";
                  mountpoint = "/efi";
                  mountOptions = ["umask=0077"];
                };
              };
              btrfs = {
                size = "100%";
                label = "disk-main-btrfs";
                content = {
                  type = "btrfs";
                  extraArgs = ["-f"];
                  subvolumes = let
                    mkMountOptions = {
                      commit ? 60,
                      compress ? 1,
                    }: [
                      "compress=zstd:${toString compress}"
                      "commit=${toString commit}"
                      "noatime"
                      "space_cache=v2"
                      "discard=async"
                    ];
                    mountOptions = mkMountOptions {compress = 1;};
                  in {
                    "@root" = {
                      mountpoint = "/";
                      inherit mountOptions;
                    };
                    "@home" = {
                      mountpoint = "/home";
                      inherit mountOptions;
                    };
                    "@nix" = {
                      mountpoint = "/nix";
                      mountOptions = mkMountOptions {
                        compress = 3;
                        commit = 120;
                      };
                    };
                    "@var/log" = {
                      mountpoint = "/var/log";
                      mountOptions = mkMountOptions {
                        compress = 3;
                        commit = 120;
                      };
                    };
                    "@var/cache" = {
                      mountpoint = "/var/cache";
                      mountOptions = mkMountOptions {
                        compress = 3;
                        commit = 120;
                      };
                    };
                    "@.snapshots" = {
                      mountpoint = "/.snapshots";
                      inherit mountOptions;
                    };
                    "@srv" = {
                      mountpoint = "/srv";
                      inherit mountOptions;
                    };
                    "@swap" = {
                      mountpoint = "/swap";
                      mountOptions = ["noatime"];
                      swap = {
                        swapfile = {
                          size = "32G";
                          priority = 10;
                        };
                      };
                    };
                  };
                };
              };
            };
          };
        };
        # ZFS
        intel-ssd = {
          type = "disk";
          device = host.drives.zfs;
          content = {
            type = "gpt";
            partitions = {
              zfs = {
                size = "100%";
                content = {
                  type = "zfs";
                  pool = "ztest";
                };
              };
            };
          };
        };
      };
      zpool = {
        ztest = {
          type = "zpool";

          options = {
            ashift = "12";
            autotrim = "on";
          };

          rootFsOptions = {
            compression = "zstd-19";
            atime = "off";
            xattr = "sa";
          };

          datasets = {
            data = {
              type = "zfs_fs";

              mountpoint = "/data";
              options = {
                mountpoint = "/data";
              };
            };
          };
        };
      };
    };
  };
}

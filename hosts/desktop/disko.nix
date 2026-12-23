# Disk layout for `nix run .#desktop-install`. Nothing here runs on a rebuild.
# It recreates the IDs hardware-configuration.nix mounts by, so that file stays the single source
# for the running system (enableConfig = false) and works before and after a reinstall.
{ inputs, ... }:
let
  luksUuid = "2d691187-0455-4ef5-8d33-dd95d46791ec";
in
{
  imports = [ inputs.disko.nixosModules.disko ];

  disko = {
    enableConfig = false;
    devices.disk.main = {
      type = "disk";
      # By serial: nvme0/nvme1 can swap between boots, and the other drives hold data.
      device = "/dev/disk/by-id/nvme-Samsung_SSD_970_EVO_Plus_2TB_S59CNM0R712504L";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              extraArgs = [ "-i" "4269F95C" ];
              mountpoint = "/boot";
              mountOptions = [ "umask=0077" ];
            };
          };
          root = {
            size = "100%";
            content = {
              type = "luks";
              name = "luks-${luksUuid}";
              extraFormatArgs = [ "--uuid" luksUuid ];
              askPassword = true;
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
                mountOptions = [ "noatime" ];
              };
            };
          };
        };
      };
    };
  };
}

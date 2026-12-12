{ emulation, platform }:
let
  board_platform = platform.extension [ ./src/adapter ];
  flavor = {
    startup = {
      kernel = {
        adapter = "linux";
        parameters = [ "quiet" ];
      };
      initramfs.adapter = "cpio";
      init.adapter = "runit";
    };
    base = {
      hierarchy.adapter = "linux";
      userland.adapter = "gnu";
      logging.adapter = "svlogd";
    };
    hardware.devices.adapter = "eudev";
    session.login = {
      adapter = "agetty";
      terminals = [ "tty1" ];
    };
    security.authentication.stack.adapter = "linux_pam";
    identity.host_name = {
      adapter = "linux";
      name = "cymenixos";
    };
  };
  system = {
    users.adapter = "account_database";
    hardware = {
      disks.target.serial = "cymenixos-target";
      firmware.platform.adapter = "libreboot";
      processor.adapter = "intel";
      model.adapter = [ "libreboot_board" ];
    };
    startup.bootloader = {
      adapter = "grub_libreboot";
      menu.timeout = 0;
      files.mount_point = "/boot";
    };
    storage = {
      adapter = "linux";
      root = {
        pool = "system";
        partition = "root";
      };
      pools.system = {
        adapter = "gpt";
        disks = [ "target" ];
        partitions = {
          boot = {
            position = 1;
            type = "0fc63daf-8483-4772-8e79-3d69d8477de4";
            size = "1G";
            subpool = {
              adapter = "lvm";
              name = "boot";
              volumes.boot.filesystem = {
                adapter = "ext4";
                mount_point = "/boot";
              };
            };
          };
          root = {
            position = 2;
            type = "0fc63daf-8483-4772-8e79-3d69d8477de4";
            filesystem.adapter = "ext4";
          };
        };
      };
      disks.adapter = "device";
    };
  };
in
emulation.installation {
  name = "libreboot_installation";
  platform = board_platform;
  inherit system flavor;
  stick_serial = "cymenixos-stick";
  board = "q35";
  controller = "ahci";
  environment_volume = "/dev/mapper/boot-boot";
}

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
      userland.adapter = "gnu";
      logging.adapter = "svlogd";
    };
    hardware.devices.adapter = "eudev";
    session.login = {
      adapter = "agetty";
      adapters.agetty.terminals = [ "tty1" ];
    };
    security.authentication.stack.adapter = "linux_pam";
    security.secrets.adapter = [ "age" ];
    identity.host_name = {
      adapter = "linux";
      name = "cymenixos";
    };
  };
  system = {
    platform.adapter = "linux";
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
      adapters.grub_libreboot.files.mount_point = "/boot";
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

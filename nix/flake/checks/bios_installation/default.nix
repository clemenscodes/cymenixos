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
      firmware.platform.adapter = "bios";
      processor.adapter = "amd";
      model.adapter = [ "bios_board" ];
    };
    startup.bootloader = {
      adapter = "grub_bios";
      menu.timeout = 0;
      adapters.grub_bios.bios_boot = {
        pool = "system";
        partition = "bios_boot";
      };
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
          bios_boot = {
            position = 0;
            size = "1M";
            type = "21686148-6449-6e6f-744e-656564454649";
          };
          root = {
            position = 1;
            type = "0fc63daf-8483-4772-8e79-3d69d8477de4";
            filesystem = {
              adapter = "ext4";
              adapters.ext4.uuid = "8c1d4f6a-2b3e-4a5c-9d7f-0e1b2c3d4e5f";
            };
          };
        };
      };
      disks.adapter = "device";
    };
  };
in
emulation.installation {
  name = "bios_installation";
  platform = board_platform;
  inherit system flavor;
  stick_serial = "cymenixos-stick";
  controller = "ahci";
}

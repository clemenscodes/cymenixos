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
      firmware.platform.adapter = "uefi";
      processor.adapter = "amd";
      model.adapter = [ "usb_board" ];
    };
    startup.bootloader = {
      adapter = "grub_efi";
      menu.timeout = 0;
      adapters.grub_efi.efi_system = {
        pool = "system";
        partition = "efi";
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
          efi = {
            position = 0;
            size = "300M";
            type = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b";
            filesystem = {
              adapter = "vfat";
              mount_point = "/efi";
              options = [ "umask=0077" ];
            };
          };
          root = {
            position = 1;
            type = "0fc63daf-8483-4772-8e79-3d69d8477de4";
            filesystem = {
              adapter = "ext4";
              adapters.ext4.uuid = "5b0e7a1c-3d9f-4c2e-8b6a-1f4d7e9c2a3b";
            };
          };
        };
      };
      disks.adapter = "device";
    };
  };
in
emulation.installation {
  name = "usb_installation";
  platform = board_platform;
  inherit system flavor;
  stick_serial = "cymenixos-stick";
}

{
  processor,
  authorized_keys,
  terminals,
  extension ? { },
}:
let
  memory_flavor = {
    startup = {
      kernel.adapter = "linux";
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
      inherit terminals;
    };
    identity.host_name = {
      adapter = "linux";
      name = "cymenixos-memory";
    };
    network = {
      connection.adapter = "udhcpc";
      remote.shell = {
        adapter = "dropbear";
        authorized_keys.root = authorized_keys;
        adapters.dropbear.remote_forwarding = "admission";
      };
    };
    package_store.adapter = "nix";
    security.authorization.adapter = "polkit";
    services.message_bus.adapter = "dbus";
  };
in
{
  system = {
    users.adapter = "account_database";
    hardware = {
      disks.memory.serial = "cymenixos-memory";
      firmware.platform.adapter = "bios";
      processor.adapter = processor;
    };
    startup.bootloader.adapter = "grub_bios";
    storage = {
      adapter = "linux";
      root = {
        pool = "system";
        partition = "root";
      };
      pools.system = {
        adapter = "memory";
        disks = [ "memory" ];
        partitions.root = {
          position = 1;
          filesystem.adapter = "squashfs";
        };
      };
      disks.adapter = "memory_image";
    };
  };
  flavors = {
    default_flavor = "console";
    console = memory_flavor // extension;
  };
}

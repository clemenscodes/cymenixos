{
  processor,
  authorized_keys,
  terminals,
  status,
  network_interfaces ? { },
  extension ? { },
}:
let
  host_key = "/etc/ssh/ssh_host_ed25519_key";
  status_invocation = status.invocation host_key terminals;
  memory_flavor = {
    startup = {
      kernel = {
        adapter = "linux";
        parameters = [ "nomodeset" ];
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
    services.programs.status = {
      adapter = "plan";
      output = "console";
      steps = [ ];
      handoff = status_invocation;
      rescue = status_invocation;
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
        host_key.file = host_key;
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
      inherit network_interfaces;
      disks.memory.serial = "cymenixos-memory";
      firmware.platform.adapter = "bios";
      processor.adapter = processor;
    };
    startup.bootloader = {
      adapter = "grub_bios";
      adapters.grub_bios.bios_boot = {
        pool = "system";
        partition = null;
      };
    };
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

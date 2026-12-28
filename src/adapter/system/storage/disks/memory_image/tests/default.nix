{ cymenixos, platform, ... }:
let
  inherit (builtins) match;
  flavor = {
    startup = {
      kernel.adapter = "linux";
      initramfs.adapter = "cpio";
      init.adapter = "runit";
    };
    base = {
      userland.adapter = "gnu";
      logging.adapter = "svlogd";
    };
    security.authentication.stack.adapter = "linux_pam";
    security.secrets.adapter = [ "age" ];
    session.login = {
      adapter = "agetty";
      adapters.agetty.terminals = [ "ttyS0" ];
    };
    identity.host_name = {
      adapter = "linux";
      name = "cymenixos";
    };
    virtualization.hardware.adapter = [ "qemu" ];
  };
  machine =
    {
      pool ? "memory",
      file_system ? "squashfs",
    }:
    platform.machine {
      system = {
        platform.adapter = "linux";
        users.adapter = "account_database";
        hardware = {
          disks.system.serial = "cymenixos-memory";
          firmware.platform.adapter = "bios";
          processor.adapter = "amd";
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
            adapter = pool;
            disks = [ "system" ];
            partitions.root = {
              position = 1;
              filesystem.adapter = file_system;
            };
          };
          disks.adapter = "memory_image";
        };
      };
      flavors = {
        default_flavor = "console";
        console = flavor;
      };
    };
  descriptions =
    arguments: map cymenixos.error.description (machine arguments).errors;
  disks_interface = (machine { }).outcome.interfaces."system.storage.disks";
  writer_text = disks_interface.writer.text;
  text_presence = pattern: match ".*${pattern}.*" writer_text != null;
in
[
  {
    name = "a memory image of a squashfs root in a pool of the memory has no error";
    outcome = descriptions { };
    expectation = [ ];
  }
  {
    name = "the memory image names the first disk of the root pool as a memory archive";
    outcome = disks_interface.disks;
    expectation = [
      {
        role = "system";
        serial = "cymenixos-memory";
        file = "memory.tar";
        medium = "memory_archive";
      }
    ];
  }
  {
    name =
      "the root is a squashfs below the identifier of its pool inside the initrd, "
      + "after the initramfs filled up to a multiple of four bytes";
    outcome = map text_presence [
      "squashfs-writer \"\\$root\" \"\\$archive/memory/system/partitions/root\""
      "truncate --size=%4 image/initrd"
      "kexec-tools-static-[^/]+/bin/kexec image/kexec"
    ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name =
      "the memory image retains nothing below the store, writes every package below /usr/lib "
      + "and starts the activation at the location of the generation there";
    outcome = map text_presence [
      "store_copy=false"
      "hierarchy-creation"
      "rm --recursive --force \"\\$root/nix/var/nix/db\""
      "init=%s/flavors/%s/activation.*generation_location"
    ];
    expectation = [
      true
      true
      true
      true
    ];
  }
  {
    name = "a root outside a pool of the memory is an error at the adapter";
    outcome = descriptions { pool = "iso9660"; };
    expectation = [
      (
        "system.storage.disks.adapter: expected a root in a pool of the medium memory_archive, "
        + "found a pool of the medium optical_disc"
      )
    ];
  }
]

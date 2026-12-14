{ cymenixos, platform, ... }:
let
  inherit (builtins) hashString match substring;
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
  root_partition = {
    pool = "system";
    partition = "root";
  };
  squashfs_root = {
    position = 1;
    filesystem.adapter = "squashfs";
  };
  machine =
    {
      partitions ? {
        root = squashfs_root;
      },
      root ? root_partition,
      roles ? [ "system" ],
      pool ? "iso9660",
      firmware ? "bios",
      bootloader ? "grub_bios",
    }:
    platform.machine {
      system = {
        platform.adapter = "linux";
        users.adapter = "account_database";
        hardware = {
          disks.system.serial = "cymenixos-medium";
          firmware.platform.adapter = firmware;
          processor.adapter = "amd";
        };
        startup.bootloader = {
          adapter = bootloader;
          adapters.${bootloader} =
            if bootloader == "grub_bios" then
              {
                bios_boot = {
                  pool = "system";
                  partition = if pool == "gpt" then "bios_boot" else null;
                };
              }
            else
              { };
        };
        storage = {
          adapter = "linux";
          inherit root;
          pools.system = {
            adapter = pool;
            disks = roles;
            inherit partitions;
          };
          disks.adapter = "optical_image";
        };
      };
      flavors = {
        default_flavor = "console";
        console = flavor;
      };
    };
  descriptions =
    arguments: map cymenixos.error.description (machine arguments).errors;
  disks_interface =
    arguments: (machine arguments).outcome.interfaces."system.storage.disks";
  writer_text = (disks_interface { }).writer.text;
  text_presence = pattern: match ".*${pattern}.*" writer_text != null;
  digest = hashString "sha256" "cymenixos pool system";
  identifier = "cymenixos-${substring 0 16 digest}";
  interfaces = (machine { }).outcome.interfaces;
  optical_image = import ../. {
    cymenixos = cymenixos // {
      ports.system.storage.disks.key = "system.storage.disks";
    };
  };
  file_system_key = "system.storage.pools.system.partitions.root.filesystem";
  ext4_errors =
    map cymenixos.error.description
      (optical_image.implementation {
        dependencies = {
          storage = interfaces."system.storage";
          disks.entries.system.serial = "cymenixos-medium";
          pools.system = interfaces."system.storage.pools.system";
          partition_file_systems."system.root" = interfaces.${file_system_key} // {
            format = "ext4";
          };
          volume_file_systems = { };
          bootloader = interfaces."system.startup.bootloader";
          kernels.console = interfaces."flavors.console.startup.kernel";
          initramfs.console = interfaces."flavors.console.startup.initramfs";
          flavors.settings.default_flavor = "console";
        };
      }).errors;
  bios_boot_partition = {
    position = 0;
    size = "1M";
  };
  root_volume = {
    bios_boot = bios_boot_partition;
    root = {
      position = 1;
      subpool = {
        adapter = "lvm";
        name = "system";
        volumes.root = {
          size = "1G";
          filesystem = {
            adapter = "ext4";
            adapters.ext4.uuid = "3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b";
          };
        };
      };
    };
  };
  gpt_partitions = {
    bios_boot = bios_boot_partition;
    root = squashfs_root // {
      position = 1;
    };
  };
in
[
  {
    name = "an optical image of a squashfs root on an iso9660 has no error";
    outcome = descriptions { };
    expectation = [ ];
  }
  {
    name = "the optical image names the first disk of the root pool as a disc";
    outcome = (disks_interface { }).disks;
    expectation = [
      {
        role = "system";
        serial = "cymenixos-medium";
        file = "disk.iso";
        medium = "optical_disc";
      }
    ];
  }
  {
    name = "the root is a squashfs at the identifier of its partition";
    outcome = text_presence (
      "fakeroot -- /nix/store/[a-z0-9]+-squashfs-writer/bin/squashfs-writer "
      + ''"[$]root" "[$]medium/partitions/root"''
    );
    expectation = true;
  }
  {
    name = "the optical image names no tool of a format";
    outcome = text_presence "mksquashfs";
    expectation = false;
  }
  {
    name = "the volume identifier of the disc is the identifier of its pool";
    outcome = text_presence "-volid ${identifier} ";
    expectation = true;
  }
  {
    name = "the disc starts the image of El Torito of its bootloader";
    outcome = {
      copy = text_presence ''grub-core-i386-pc-eltorito[.]img "[$]medium/boot_code[.]img"'';
      boot = text_presence "-eltorito-boot boot_code[.]img -no-emul-boot ";
    };
    expectation = {
      copy = true;
      boot = true;
    };
  }
  {
    name = "the writer places the boot files and the menu on the disc";
    outcome = {
      activation = text_presence "init=@generation@/flavors/console/activation";
      boot = text_presence "[$]medium/boot/cymenixos/[$]generation_name/console";
      menu = text_presence ''> "[$]medium/boot/grub/grub[.]cfg"'';
    };
    expectation = {
      activation = true;
      boot = true;
      menu = true;
    };
  }
  {
    name = "a root of a format the optical image cannot write is an error";
    outcome = ext4_errors;
    expectation = [
      (
        "adapter: expected a root file system the optical image writes, "
        + "squashfs, found ext4"
      )
    ];
  }
  {
    name = "a root whose partition has no file system is an error";
    outcome = descriptions { partitions.root.position = 1; };
    expectation = [
      "system.storage.disks: root partition root has no file system"
    ];
  }
  {
    name = "a pool of the root without an identifier is an error";
    outcome = descriptions {
      pool = "gpt";
      partitions = gpt_partitions;
    };
    expectation = [
      (
        "system.storage.disks: root pool system has no identifier for the "
        + "initramfs"
      )
    ];
  }
  {
    name = "a pool of the root without a disk is an error";
    outcome = descriptions { roles = [ ]; };
    expectation = [
      "system.storage.disks: root pool system has no disk"
    ];
  }
  {
    name = "a bootloader without the installation of an optical disc is an error";
    outcome = descriptions {
      firmware = "libreboot";
      bootloader = "grub_libreboot";
    };
    expectation = [
      (
        "system.storage.disks: bootloader has no installation for medium "
        + "optical_disc"
      )
    ];
  }
  {
    name = "a root on a volume of a subpool is an error";
    outcome = descriptions {
      pool = "gpt";
      partitions = root_volume;
      root = root_partition // {
        volume = "root";
      };
    };
    expectation = [
      (
        "system.storage.disks.adapter: expected a root file system on a "
        + "partition, found the volume root of a subpool"
      )
    ];
  }
  {
    name = "an image above the capacity of the disc is an error of the writer";
    outcome = {
      capacity = text_presence ''disc_capacity=[$][(]numfmt --from=iec "[$]capacity"[)]'';
      comparison = text_presence ''if [[] "[$]disc_size" -gt "[$]disc_capacity" []]; then'';
      refusal = text_presence (
        "bytes exceeds\" [\\]\n *"
        + "\"capacity of [$]disc_capacity bytes\" >&2\n *exit 1"
      );
    };
    expectation = {
      capacity = true;
      comparison = true;
      refusal = true;
    };
  }
]

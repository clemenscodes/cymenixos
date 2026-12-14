{ cymenixos, ... }:
let
  inherit (builtins) match;
  coreboot =
    cymenixos.tree.nodes."system/hardware/firmware/flash".adapters.coreboot;
  grub_node = {
    payload_name = "img/grub2";
    rescue = {
      authorized_keys = [ "ssh-ed25519 AAAA owner" ];
      port = 22;
    };
    signature = {
      public_keys = [ "/keys/card.gpg" ];
      signer = "0123ABCD";
    };
    menu = {
      superuser = "owner";
      password_hash = "grub.pbkdf2.sha512.10000.AA.BB";
    };
  };
  writer =
    (coreboot.implementation {
      node = grub_node;
      settings = { };
      dependencies.realizations.bootloader = [ ];
    }).interface.writer;
  text_presence = pattern: match ".*${pattern}.*" writer.text != null;
  menu_writer_text =
    bootloader:
    (coreboot.implementation {
      node = grub_node;
      settings = { };
      dependencies.realizations.bootloader = [ { value = bootloader; } ];
    }).interface.writer.text;
  boot_volume_text = menu_writer_text {
    files.mount_point = "/boot";
    menu.path = "/boot/grub/grub.cfg";
  };
  root_volume_text = menu_writer_text {
    files.mount_point = "/";
    menu.path = "/grub/grub.cfg";
  };
  unlocker_outcome =
    menu:
    coreboot.implementation {
      settings = { };
      node = grub_node // {
        payload_name = "fallback/payload";
        inherit menu;
      };
      dependencies.realizations.bootloader = [
        {
          value.payload = {
            kernel = "/nix/store/a-kernel/kernel";
            initramfs = "/nix/store/an-initramfs/initrd";
            command_line = "console=ttyS0";
          };
        }
      ];
    };
  unlocker_text = (unlocker_outcome null).interface.writer.text;
  protection_outcome =
    protection:
    coreboot.implementation {
      settings = { };
      node = grub_node // {
        payload_name = "fallback/payload";
        inherit protection;
      };
      dependencies.realizations.bootloader = [ ];
    };
  graphics_bios = {
    image = {
      url = "https://example.org/update.iso";
      hash = "sha256-joqG3+ujgcwotFI7ImQixp7dLCyIxNHvUrMFndvfkqY=";
    };
    member = {
      path = "FLASH/FIRMWARE.FL1";
      offset = 16384;
    };
    digest = "48e9ddb9c119a720d58d5e64d1c38486d587679e4dc138269177e127f8fc266e";
    identifier = "8086,0406";
  };
  options_protection = {
    configuration = "/nix/store/a-board/config";
    lock = false;
    options = {
      switches = {
        MAINBOARD_USE_LIBGFXINIT = false;
        VGA_ROM_RUN = true;
      };
      values.CBFS_SIZE = "0xbdf000";
    };
    inherit graphics_bios;
  };
  protection_error_paths =
    protection:
    map (stated_error: stated_error.path) (
      (protection_outcome protection).errors or [ ]
    );
  protection_writer_text =
    protection: (protection_outcome protection).interface.writer.text;
  refused_protection = options_protection // {
    options = {
      switches.vga_rom_run = true;
      values.CBFS_SIZE = "0xbdf000\nCONFIG_VGA_ROM_RUN=y";
    };
    graphics_bios = graphics_bios // {
      digest = "48E9";
    };
  };
  unlocker_presence = pattern: match ".*${pattern}.*" unlocker_text != null;
in
[
  {
    name = "the writer embeds the keys of the cards and replaces the payload it names";
    outcome = map text_presence [
      "--pubkey /keys/card.gpg"
      "add-payload -f \"\\$work/grub.elf\" -n img/grub2"
      "--local-user 0123ABCD --detach-sign"
      "rescue/initramfs.sig"
    ];
    expectation = [
      true
      true
      true
      true
    ];
  }
  {
    name =
      "the GRUB of the flash reads every format of the boot files that the menu of GRUB names, "
      + "ext4, btrfs and ZFS on LVM and LUKS";
    outcome = map text_presence [
      " ext2 "
      " btrfs "
      " lvm "
      " luks2 "
      " zfs"
    ];
    expectation = [
      true
      true
      true
      true
      true
    ];
  }
  {
    name =
      "a bootloader with a payload of its own replaces GRUB and the rescue in the flash, without a"
      + " menu of GRUB";
    outcome = map unlocker_presence [
      "add-payload -f /nix/store/a-kernel/kernel"
      "-I /nix/store/an-initramfs/initrd -C 'console=ttyS0'"
      "grub-mkimage"
      "rescue/initramfs[^.]"
    ];
    expectation = [
      true
      true
      false
      true
    ];
  }
  {
    name =
      "the GRUB of the flash loads the menu at the path the bootloader states within its"
      + " file system, and without a bootloader it offers its rescue alone";
    outcome = {
      equal_location = boot_volume_text == root_volume_text;
      bootloader_absence = boot_volume_text == writer.text;
    };
    expectation = {
      equal_location = true;
      bootloader_absence = false;
    };
  }
  {
    name = "a GRUB in the flash without its menu is an error";
    outcome =
      map (stated_error: stated_error.variant)
        (coreboot.implementation {
          settings = { };
          node = grub_node // {
            menu = null;
          };
          dependencies.realizations.bootloader = [ ];
        }).errors;
    expectation = [ "type_mismatch" ];
  }
  {
    name =
      "the options and the graphics BIOS of the protection change the board that replaces the"
      + " BIOS region";
    outcome = {
      errors = protection_error_paths options_protection;
      bios_change =
        protection_writer_text options_protection
        != protection_writer_text (options_protection // { graphics_bios = null; });
      option_change =
        protection_writer_text options_protection
        != protection_writer_text (options_protection // { options = { }; });
    };
    expectation = {
      errors = [ ];
      bios_change = true;
      option_change = true;
    };
  }
  {
    name =
      "an option whose name is no Kconfig name, a value of several lines and a digest that is no"
      + " SHA-256 are errors";
    outcome = protection_error_paths refused_protection;
    expectation = [
      [
        "protection"
        "options"
        "switches"
        "vga_rom_run"
      ]
      [
        "protection"
        "options"
        "values"
        "CBFS_SIZE"
      ]
      [
        "protection"
        "graphics_bios"
        "digest"
      ]
    ];
  }
]

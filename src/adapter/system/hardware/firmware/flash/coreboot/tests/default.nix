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
      dependencies.bootloader = null;
    }).interface.writer;
  text_presence = pattern: match ".*${pattern}.*" writer.text != null;
  unlocker_outcome =
    menu:
    coreboot.implementation {
      node = grub_node // {
        payload_name = "fallback/payload";
        inherit menu;
      };
      dependencies.bootloader.payload = {
        kernel = "/nix/store/a-kernel/kernel";
        initramfs = "/nix/store/an-initramfs/initrd";
        command_line = "console=ttyS0";
      };
    };
  unlocker_text = (unlocker_outcome null).interface.writer.text;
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
    name = "a GRUB in the flash without its menu is an error";
    outcome =
      map (stated_error: stated_error.variant)
        (coreboot.implementation {
          node = grub_node // {
            menu = null;
          };
          dependencies.bootloader = null;
        }).errors;
    expectation = [ "type_mismatch" ];
  }
]

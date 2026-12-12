# coreboot

The adapter `coreboot` of the port `system.hardware.firmware.flash`: the image of the flash of a
machine of coreboot with a GRUB that trusts the cards of the owner alone and a system of rescue
beside it, or, where the bootloader of the machine states a `payload`, with that kernel and its
initramfs as the payload of Linux under the `payload_name`, its command line beside them, in place of
GRUB and the rescue, whose files the writer removes from a saved image, so the flash starts the
unlocker alone and needs no `menu`, which is an error only beside GRUB. Its `writer` takes a saved image, the path of the new one and the file of the host key of
the rescue, and changes a copy of the saved image, so the image never enters the store.

- GRUB is the image of `grub-mkimage` for the platform `coreboot`, under the `payload_name` of the
  settings, with every module it needs inside, among them the mass storage of USB, the volumes of
  LVM, the file systems ext4, btrfs, ZFS, FAT and squashfs that the menu of GRUB names among its
  `formats`, so a `/boot` on any of them starts, and LUKS, which its shell opens with `cryptomount`
  by hand; the menu opens no encrypted disk, so a `/boot` inside LUKS does not start from it, and `loadenv`, which reads the next entry that `cymenixos next` chooses, and with the `public_keys` of the signature embedded, so it sets `check_signatures` to
  `enforce` and loads no file without a detached signature of one of those keys, its own menu among
  them. Its embedded configuration starts that menu from `(cbfsdisk)/rescue/grub.cfg`.
- The menu first loads the font `euro.pf2` of GRUB, signed like every file of the rescue, whose
  glyphs draw the lines of the frame of the menu and its arrows, which the font built into GRUB
  lacks. It names the `superuser` of the settings with the `password_hash`, so editing an entry and
  the command line need the password, while both entries start without it. Its first entry finds
  `/boot/grub/grub.cfg` on the disks with the check of signatures off, since the search only opens
  the file to find it and loads nothing, turns the check on again and loads it where its signature
  exists, and otherwise states `flash: the menu of the disk has no signature` and ends without an
  error, so GRUB falls back at once instead of waiting for a key, and where that fails, such as when
  the disk does not start or a file lacks a valid signature, GRUB falls back to its second entry,
  the rescue.
- The rescue is the `kernel` of the part `rescue_kernel` and the `initramfs` of the part
  `rescue_initramfs` with an archive behind it that contains the host key, below `rescue` in the
  CBFS. The writer shreds every file of its work directory when it ends, also when a signature or
  `cbfstool` fails, and writes the new image with the mode 0600, since it contains the host key.
- The writer signs the menu, the kernel and the initramfs with `gpg` with the key of the `signer`,
  or the default key of the person who writes, such as the key of a card, which asks for a touch.

The disks of a machine whose flash checks signatures start only from boot files with signatures of a
card; until the transition signs them, the machine starts its rescue.

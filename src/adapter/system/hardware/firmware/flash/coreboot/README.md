# coreboot

The adapter `coreboot` of the port `system.hardware.firmware.flash`: the image of the flash of a
machine of coreboot with a GRUB that trusts the cards of the owner alone and a system of rescue
beside it, or, where the bootloader of the machine states a `payload`, with that kernel and its
initramfs as the payload of Linux under the `payload_name`, its command line beside them, instead of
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
  the command line need the password, while both entries start without it. Its first entry, which
  exists only where the machine has a bootloader, finds the menu the bootloader states in the `path`
  of its `menu`, at its location within the file system at the `mount_point` of its `files`, on the
  disks with the check of signatures off, since the search only opens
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
  or the default key of the account that writes, such as the key of a card, which asks for a touch.

The disks of a machine whose flash checks signatures start only from boot files with signatures of a
card; until the transition signs them, the machine starts its rescue.

Its settings state what only coreboot knows:

- `payload_name` is the name in the CBFS under which the GRUB of the image lives,
  `fallback/payload` by default, where coreboot starts it, or `img/grub2` of Libreboot, where its
  SeaBIOS starts it.
- `rescue` is the system of rescue in the flash: the `authorized_keys` of root, the keys of the
  cards of the owner, and the `port` of its SSH, 22 by default.
- `menu` names the `superuser` of GRUB and the `password_hash` of the password, a hash of
  `grub-mkpasswd-pbkdf2`, never the password itself.

- `protection` names the `configuration` of coreboot of the board, such as the file `config` in
  the CBFS of the saved image; the writer then replaces the BIOS region of the saved image, the
  region its descriptor names, with coreboot built from it, and refuses a board of another size or whose BIOS does
  not start within that region and end where it ends, so the `CBFS_SIZE` of the configuration may
  reach the size of that region, which coreboot aligns to 64 KiB, and its GRUB becomes the payload of coreboot, since that replaces
  SeaBIOS, the path around the signatures. Its `lock`, off by default, makes that coreboot lock
  the controller of the flash, read only as a whole and writable in SMM alone, at every start, so
  neither the system nor its root rewrites the flash; once locked, only an external programmer
  writes it again, so the lock is the last step, once everything in the flash works on the
  machine. Without the lock, the flash stays writable from the running system.
  The `configuration` is a file, a path or the text of one. Its `options` change it before
  coreboot reads it: every Kconfig option they name loses each line of the configuration that sets
  it or states it is not set, and comes after it as they state it. The `switches` map the name of
  an option without its prefix `CONFIG_` to a boolean, `true` for `=y` and `false` for not set,
  and the `values` map such a name to the text after the equals sign as Kconfig writes it, with the
  quotes of a string, such as `"\"ThinkPad W541\""`, or a number, such as `"0xbdf000"`. A name of
  anything but capitals, digits and underscores, or a value of several lines, is an error.
  Its `graphics_bios`, `null` by default, is the option ROM of the graphics that coreboot runs in
  location of its own initialization of the graphics, as the part `graphics_bios` takes it out of an
  update image of the vendor: the `image` with its `url` and its `hash`, the `member` at its
  `path` in the FAT file system `offset` bytes into the El Torito boot image of the image, the
  SHA-256 `digest` of the option ROM inside that member, and the PCI `identifier` of the device it
  belongs to, such as `8086,0406`. coreboot then embeds it with `VGA_BIOS`, `VGA_BIOS_FILE` and
  `VGA_BIOS_ID`, and whether it runs, and how, is a matter of the `options`, such as `VGA_ROM_RUN`.

It reads the bootloader of the machine, where there is one, from the channel `bootloader` of the
interface `linux`, and knows no adapter of it: a bootloader that offers a `payload` puts its kernel and its initramfs into the flash in
location of GRUB, and every other bootloader names the menu that GRUB loads. Without a bootloader the
GRUB of the flash offers its rescue alone.

In a machine that QEMU emulates it offers in the channel `emulation` a flash without its `protection`, since QEMU has no flash of an Intel chipset to lock, and a menu with the hash of a test password.

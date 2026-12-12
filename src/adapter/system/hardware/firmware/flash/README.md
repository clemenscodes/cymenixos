# Flash

The port `system.hardware.firmware.flash`, an `Option`: the image of the flash of a machine whose
firmware is coreboot, such as Libreboot, beside the port `platform`, which states how that firmware
starts the disk. It depends on the bootloader of the machine, where there is one: a bootloader whose
interface states a `payload`, such as `linux_unlocker`, puts its kernel and its initramfs into the
flash in place of GRUB. Its settings state four things.

- `payload_name` is the name in the CBFS under which the GRUB of the image lives,
  `fallback/payload` by default, where coreboot starts it, or `img/grub2` of Libreboot, where its
  SeaBIOS starts it.
- `rescue` is the system of rescue in the flash: the `authorized_keys` of root, the keys of the
  cards of the owner, and the `port` of its SSH, 22 by default.
- `signature` names the `public_keys` of the cards, each a file of an exported public key of
  OpenPGP that GRUB embeds and trusts alone, and the `signer`, the key with which the writer signs
  the files of the rescue, such as the fingerprint of a card.
- `menu` names the `superuser` of GRUB and the `password_hash` of the password, a hash of
  `grub-mkpasswd-pbkdf2`, never the password itself.

- `protection` names the `configuration` of coreboot of the board, such as the file `config` in
  the CBFS of the saved image; the writer then replaces the BIOS region of the saved image with
  coreboot built from it, and its GRUB becomes the payload of coreboot, since that replaces
  SeaBIOS, the path around the signatures. Its `lock`, off by default, makes that coreboot lock
  the controller of the flash, read only as a whole and writable in SMM alone, at every start, so
  neither the system nor its root rewrites the flash; once locked, only an external programmer
  writes it again, so the lock is the last step, once everything in the flash works on the
  machine. Without the lock, the flash stays writable from the running system.

Its interface states the `writer`, the program that makes the image of the flash from a saved
image, outside the store, since the host key of the rescue never enters it.

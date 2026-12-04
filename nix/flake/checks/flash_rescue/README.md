# The gate of the rescue in the flash

The writer of the flash of a machine of coreboot changes an image of coreboot for QEMU, built by the
part `coreboot_image`: it adds a GRUB that embeds the public key of a card of `foreign_code` and
checks every signature, a menu signed with that card, and the rescue with the key of SSH of the
owner and a host key the gate creates, signed as well. QEMU starts that image as its firmware, with
the disk on AHCI, which GRUB reads, as a ThinkPad has it. Its GRUB finds the menu of the disk, which
nobody signed, refuses it and falls back to the rescue, which must state that it is ready. The gate
then logs in over SSH through a port QEMU forwards: the rescue must refuse the key of a stranger and
accept the key of the owner, whose session finds the disk of AHCI, the interface of kexec and the
driver of USB storage, without which the rescue could neither write a disk nor start a system, and
then writes to the console of the machine. A prompt of GRUB to press a key is an error, since a
machine far from its owner must reach its rescue alone.

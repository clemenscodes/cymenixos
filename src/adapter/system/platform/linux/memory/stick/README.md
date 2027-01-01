# Memory stick

`platform.memory_stick` takes the image of a system in memory, such as `memory_image` of a
generation, and returns `stick.raw`, the image of a USB stick that boots that system through UEFI,
and `generation`, the generation of that system. The stick has one EFI system partition of FAT32
with a standalone GRUB at `EFI/BOOT/BOOTX64.EFI`, and the kernel, the initramfs and the command
line of the image below `cymenixos-memory`, so a machine without a system on its disks starts the
system in memory from it, and `cymenixos deploy` continues there as in a system in memory it
started itself. A machine without UEFI whose firmware contains GRUB, as Libreboot does, starts the
same system through `grub/grub.cfg`, which the menu of that firmware finds on the stick. Where
GRUB cannot read the kernel or the initramfs, the menu states that and starts no kernel, since a kernel
without its initramfs only panics. Every generation offers it as `memory_stick`, such as `.#oro.memory_stick`.

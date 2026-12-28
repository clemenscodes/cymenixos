# GRUB for UEFI

The adapter `grub_efi` of the port `system.startup.bootloader`: GRUB for a firmware that starts a
program from the EFI system partition, as UEFI does. It depends on the platform of the firmware and
refuses a firmware that starts anything else. Its menu, its settings and its phases are those of the
menu of the family `grub`, which every GRUB shares, so it reads the boot
files of ext4, btrfs, vfat and squashfs below `/boot`, never from the EFI system partition. It asks
the menu for the entry `Firmware setup`, which opens the setup of the firmware.

Its setting `efi_system`, the `pool` and the `partition` of its EFI system partition, has no
default: the machine declares that partition with its type, size, file system and mount point, and
`grub_efi` names it. It finds the mount point of that partition among the file systems it receives,
so the menu, the entries of the firmware, its drivers, the starts it names and the start of the system
in memory use the mount point the machine declares and assume none; a partition without a mounted
file system is an error at `efi_system`. Its offer in the channel `bootloader` states the `installation` of
the installation of the family `grub`, which `grub_bios` shares: the tree of that EFI system partition with
GRUB at `EFI/BOOT/BOOTX64.EFI`, its pool, its partition and its mount point, which the writer of an
image and the installation onto a disk copy onto that partition on every disk of its pool, and,
where its setting `bios_boot` names a BIOS boot partition, the code for the BIOS, which fills it,
so such a disk also starts through a BIOS.

Its setting `firmware.confirmed_drivers` names the drivers of UEFI, by their file names and in their
order, that the owner confirmed on the firmware of the machine after a start with them succeeded.
Only for exactly that set does the menu location and register the drivers that read the boot files, as
the part `firmware_driver` of the menu states; by default it names none, and the firmware then
loads no driver of CymenixOS.

It depends on the port `system.startup.signature`, where the machine states one: it checks the
signed image of that port against its own program, writes the keys of Secure Boot of its offer
in Setup Mode, and hands the menu the `signing` of the port, so the program `image` signs GRUB, its
drivers and every kernel and the program `file` writes the signatures of its setting `signature`.
Its offer in the channel `bootloader` states that program `image` as `efi_signature`, with which the start of the system in
memory signs its kernel.

It reads the values the selected adapters offer in the channel `boot` of the interface `linux`.

It offers the partitions it names, its `efi_system` and its `bios_boot` where it states them, in the
channel `boot_partitions`, whatever its errors, so the adapter of the pool types exactly those
partitions and the pull never waits for its menu.

In a machine that QEMU emulates it offers in the channel `emulation` to sign nothing, since its signature asks a card of the owner.

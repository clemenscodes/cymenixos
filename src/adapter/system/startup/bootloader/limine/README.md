# Limine

The adapter `limine` of the port `system.startup.bootloader`: the bootloader limine, which starts
on a BIOS and on UEFI alike, so it accepts a firmware that starts the boot sector or a program of
UEFI and refuses one that reads a menu of GRUB. Limine reads FAT alone, so its offer in the channel `bootloader` states the
format `vfat`, and the boot files belong on a partition of vfat, such as `/boot`, which the storage
checks. Its menu is `limine/limine.conf` on that partition, which limine finds on the disk it
started from, with an entry for every flavor whose kernel, initramfs and archive of early files are
paths `boot():` on the partition of the menu.

Its offer in the channel `bootloader` states its `installation`: `disk` is the program of its part `installation`, which
writes the boot sector and the second stage of limine with `limine bios-install` into the BIOS
boot partition its setting `bios_boot` names, or into the gap of a disk of MBR where it names none;
`efi_system` is the tree of its part `trees` that belongs on the EFI system partition its setting
`efi_system` names, limine at `EFI/BOOT/BOOTX64.EFI`, with the mount point of the file system of
that partition; and `boot_tree` is the tree that belongs below the mount point of the boot files,
`limine/limine-bios.sys`, the stage that limine started from a BIOS reads from FAT. Each setting is
optional, and a machine that names both starts through either firmware. A partition `efi_system`
names without a mounted file system is an error at `efi_system`.

Its menu reads the archive of the early files that `platform.early_archive` writes, whose writer
its offer in the channel `bootloader` states as an invocation of the phases `transition` and `boot`.

Where the default flavor states a theme, the header of its menu colours the terminal of limine with
the palette of that theme, from `foreign_code/terminal.conf`: the background, the foreground and the
eight regular and eight bright colours of the terminal, each opaque. Its setting `appearance` is the exception of
that concern, so `appearance.theme = null` retains the colours of limine.

Limine predicts no measurement of its start, so a program that seals a key to those measurements,
such as the host key of an endpoint in the TPM, is an error at `measured_programs`: nothing would
be sealed, and a start whose key the TPM never releases would restart without end.

It reads the values the selected adapters offer in the channel `boot` of the interface `linux`.

It offers the partitions it names, its `efi_system` and its `bios_boot` where it states them, in the
channel `boot_partitions`, whatever its errors, so the adapter of the pool types exactly those
partitions and the pull never waits for its menu.

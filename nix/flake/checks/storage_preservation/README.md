# Storage preservation

Boots an installer in QEMU with an empty disk of a target machine of UEFI and writes another system
onto it first: a GUID partition table with an EFI system partition of FAT32 that contains a file of a
foreign boot manager and a data partition with a file of its own. The target states both as
partitions with a `preservation`, the first of the kind `efi_system`, so it shares that partition
instead of adding its own, and a root of ext4 in the free space after them. The installer runs
`cymenixos install`, and the gate fails unless both foreign partitions keep their
identifiers and their files, the shared EFI system partition gains `EFI/BOOT/BOOTX64.EFI` of
`grub_efi`, and `cymenixos install --plan` then ends with 0, within 300 seconds after the start of
the installer, or unless the target then boots alone through OVMF to the login prompt within 20
seconds from the start of QEMU.

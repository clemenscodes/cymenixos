# The tree of the EFI system partition

The part `system_tree` of the installation of the family `grub`: the files that belong on every EFI system
partition, the core image of GRUB for `x86_64-efi` at `EFI/BOOT/BOOTX64.EFI`, the path at which
UEFI starts a disk without an entry of its own in the memory of the firmware, so the disk starts on
any machine with UEFI, as a removable disk does.

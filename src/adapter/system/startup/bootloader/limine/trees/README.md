# Trees

The part `trees` of the adapter `limine`: the files of limine that belong on a disk, as two trees.
`efi_system` contains `EFI/BOOT/BOOTX64.EFI`, which UEFI starts from the EFI system partition, and
`boot` contains `limine/limine-bios.sys`, the stage of the BIOS that limine reads from the file system
of its menu.

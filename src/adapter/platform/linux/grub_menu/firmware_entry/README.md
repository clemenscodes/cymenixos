# Firmware entry

The program `firmware-entry` of the menu of GRUB, which places the start of one flavor directly in
the firmware, for a flavor whose kernel states `firmware_entry`, so no program but the kernel
authenticates that start, as Easy Anti-Cheat Linux v2 demands of a kernel signed by the CachyOS
EAC CA. Its single argument is the name of the flavor.

It reads the menu the bootloader wrote and takes the first entry whose identifier starts with the
flavor, the newest generation of it, with its kernel, its command line and its initramfs. It copies
the kernel, unchanged, to `EFI/cymenixos/<flavor>/kernel.efi` and the initramfs to
`EFI/cymenixos/<flavor>/initramfs` on the EFI system partition, and creates the entry
`CymenixOS <flavor>` of the firmware with `efibootmgr --create-only`, which starts that kernel with
the command line of the entry and `initrd=` of the copy, and changes neither the order of the
entries nor `BootNext`. Every earlier entry of that label is removed first. The file `entry` beside
the copies keeps the digests of both files and the command line, so a start that changes none of
them changes no variable of the firmware.

The kernel measures its command line and its initramfs into PCR 9 as it does under GRUB, and the
firmware verifies the kernel against its database of Secure Boot. The initramfs of such a start is
verified by no signature, unlike under a GRUB that checks signatures.

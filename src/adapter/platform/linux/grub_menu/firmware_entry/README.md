# Firmware entry

The part of the menu of GRUB that places the start of a flavor directly in the firmware, for every
flavor whose kernel states `firmware_entry`, so no program but the kernel authenticates that start,
as Easy Anti-Cheat Linux v2 demands of a kernel signed by the CachyOS EAC CA. For every such flavor
it yields the program `firmware-entry-<flavor>`, a step of the plan `signature`, which knows its
flavor and takes no argument.

It reads the menu the bootloader wrote and takes the first entry whose identifier starts with the
flavor, the newest generation of it, with its kernel, its command line and its initramfs. It copies
the kernel, unchanged, to `EFI/cymenixos/<flavor>/kernel.efi` and the initramfs to
`EFI/cymenixos/<flavor>/initramfs` on the EFI system partition, and creates the entry
`CymenixOS <flavor>` of the firmware with `efibootmgr --create-only`, which starts that kernel with
the command line of the entry and `initrd=` of the copy, and changes neither the order of the
entries nor `BootNext`. Every earlier entry of that label is removed first. The file `entry` beside
the copies keeps the digests of both files and the command line, so a start that changes none of
them changes no variable of the firmware. A machine without EFI variables, such as an installer
that writes the disks of another machine, still receives the copies, and the step states in one
line that the entry follows at the next activation, writes no file `entry`, and ends without an
error, so the first activation on the machine itself creates the entry.

The part yields as well, for every such flavor, the program `firmware-selection-<flavor>`, which the
interface of the bootloader offers in `firmware_selections`: it finds the entry `CymenixOS <flavor>`
of the firmware and sets `BootNext` to it, so the next start, and that one alone, starts the flavor
through the firmware, which `cymenixos next <flavor>` runs.

On every GRUB of UEFI, with or without such a flavor, its step `firmware entry removal` removes what
no flavor states any more: every directory below `EFI/cymenixos` and every entry of the firmware
labelled `CymenixOS <flavor>` whose flavor no kernel names as a firmware entry, and `EFI/cymenixos`
itself once it is empty. A machine where `EFI/cymenixos` does not exist, which never had such an
entry, reads no variable of the firmware at all. A machine without EFI variables removes the directories alone.

The kernel measures its command line and its initramfs into PCR 9 as it does under GRUB, and the
firmware verifies the kernel against its database of Secure Boot. The initramfs of such a start is
verified by no signature, unlike under a GRUB that checks signatures.

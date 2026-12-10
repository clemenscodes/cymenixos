# Firmware entry

The part of the menu of GRUB that places the starts of a flavor directly in the firmware, for every
flavor whose kernel states `firmware_entry`, so no program but the kernel authenticates such a
start, as Easy Anti-Cheat Linux v2 demands of a kernel signed by the CachyOS EAC CA. Every
generation of such a flavor that the menu keeps has an entry of its own, `Boot####` with a number
fixed by rule: the high byte is the block of the flavor, which `grub_menu` derives from the name of
the flavor, and the low byte is the number of the generation modulo 256, so the generation 5 of
`eac`, whose block is `ED`, is `BootED05`. The menu of GRUB starts that generation with
`bootnext ED05`, which sets `BootNext` and restarts, so the firmware starts the generation once,
without GRUB in its chain.

For every such flavor it yields the program `firmware-entry-<flavor>`, a step of the plan
`signature`, which reads the list of firmware generations that the transition writes beside the
menu, one line for each generation, `<number> <flavor> <generation> <kernel> <initramfs>
<parameters>`, newest first. For every generation of its flavor it copies the kernel and the
initramfs unchanged to `EFI/cymenixos/<flavor>` on the EFI system partition, each named after the
first 16 digits of its sha256, `<digest>.efi` and `<digest>.img`, so generations that share a file
share its copy, and creates `Boot<number>` with the label `CymenixOS <flavor> <generation>` and
`efibootmgr --create-only --bootnum`, which starts that kernel with the command line of the
generation and `initrd=` of the copy, and changes neither `BootOrder`, where GRUB stays, nor
`BootNext`. A file `Boot<number>` beside the copies keeps the label, the names of both copies and the
command line of the entry, so an activation that changes none of them writes no variable of the
firmware. A generation whose copies do not fit on the partition, with 4 MiB to spare, or whose
entry the firmware refuses, such as a full NVRAM, is left out with a line that names it, and the
older generations come last, so the newest are the ones that fit. Copies and entries of the flavor
that no generation of the list names any more are removed, the single entry `CymenixOS <flavor>` of
earlier versions among them. A machine without EFI variables, such as an installer that writes the
disks of another machine, still receives the copies, and the step states in one line that the
entries follow at the next activation.

The part yields as well, for every such flavor, the program `firmware-selection-<flavor>`, which the
interface of the bootloader offers in `firmware_selections`: it takes the number of a generation,
finds its entry in the firmware by its number and its label, and sets `BootNext` to it, so the next
start, and that one alone, starts that generation through the firmware, which
`cymenixos next <flavor> <generation>` runs.

On every GRUB of UEFI, with or without such a flavor, its step `firmware entry removal` removes what
no flavor states any more: every directory below `EFI/cymenixos` and every entry of the firmware
labelled `CymenixOS <flavor> ...` whose flavor no kernel names as a firmware entry, and
`EFI/cymenixos` itself once it is empty. It keeps the directory `drivers`, the copies of the drivers
of the firmware that the part `firmware_driver` places. A machine where `EFI/cymenixos` does not exist, which never
had such an entry, reads no variable of the firmware at all. A machine without EFI variables
removes the directories alone.

The kernel measures its command line and its initramfs into PCR 9 as it does under GRUB, and the
firmware verifies the kernel against its database of Secure Boot. The initramfs of such a start is
verified by no signature, unlike under a GRUB that checks signatures. The measurement predicts the
start of the newest generation of every such flavor alone, so the sealing of the host key of the
unlocking covers that start, while an older generation of the flavor starts without the unlocking
from afar.

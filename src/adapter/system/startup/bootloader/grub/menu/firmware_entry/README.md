# Firmware entry

The part of the menu of GRUB that writes the starts of a flavor directly in the firmware, for every
flavor whose kernel states `firmware_entry`, so no program but the kernel authenticates such a
start, as Easy Anti-Cheat Linux v2 demands of a kernel signed by the CachyOS EAC CA. Every
generation of such a flavor that the menu retains has an entry of its own, `Boot####` with a number
fixed by rule: the high byte is the block of the flavor, which the menu derives from the name of
the flavor, and the low byte is the number of the generation modulo 256, so the generation 5 of
`eac`, whose block is `ED`, is `BootED05`. The menu of GRUB starts that generation with
`bootnext ED05`, which sets `BootNext` and restarts, so the firmware starts the generation once,
without GRUB in its chain. Where the firmware retains no `BootED05` or refuses `BootNext`, the entry
starts the same generation through GRUB instead, as the menu of GRUB states.

For every such flavor it yields an invocation of the program `firmware-entry-<flavor>`, which the
menu lists in the phase `signature`, and which reads the list of firmware generations that the transition writes beside the
menu, one line for each generation, `<number> <flavor> <generation> <kernel> <initramfs>
<parameters>`, newest first, and writes `Boot<number>` with the label `CymenixOS <flavor>
<generation>` for every generation of its flavor itself, through efivarfs, with the functions of the
part `load_option`: the attribute `LOAD_OPTION_ACTIVE`, the full device path of the kernel from the
root of PCI down, and the command line of the generation with `initrd=` in UTF-16. It changes
neither `BootOrder`, where GRUB stays, nor `BootNext`.

Where the firmware reads the boot files, the entry starts every generation from them, with no copy:
`firmware-file-system` of `load_option` names the device of the file system of the boot files, its
partition, its volume of LVM, which the volume driver shows to the firmware, or for a dataset of ZFS
a vdev of its pool, and the entry names the kernel and the initramfs by the `root` of that file
system, which the menu hands it, followed by their paths below the mount point of the boot files,
with backslashes: a kernel at `/boot/cymenixos/<kernel>` is `\cymenixos\<kernel>` on a file system
mounted at `/boot` whole, `\boot\cymenixos\<kernel>` on the subvolume `boot` of btrfs and
`\boot@\cymenixos\<kernel>` on the dataset `boot` of ZFS, the syntax of GRUB, which EfiFs is made of.
The firmware reads that file system through the drivers that the part `firmware_driver` registers,
a volume of LVM through the volume driver and ext4, btrfs or zfs through EfiFs, and vfat on its own,
so the location of the kernels grows with the volume and every generation the menu retains has its
entry.

Where the firmware cannot read the boot files, even with the drivers, the entry falls back to copies
on the EFI system partition: where the file system states no drivers for the firmware, such as one
on a volume of LUKS, or where `firmware-file-system` refuses it at run time, such as a partition
without GPT or a disk of USB. Then it copies the kernel and the
initramfs unchanged to `EFI/cymenixos/<flavor>` on the EFI system partition, each named after the
first 16 digits of its sha256, `<digest>.efi` and `<digest>.img`, so generations that share a file
share its copy, and the entry names the copies on the path of that partition. A generation whose
copies do not fit on the partition, with 4 MiB to spare, is left out with a line that names it, and
the older generations come last, so the newest are the ones that fit.

The program compares the bytes of every entry with the variable the firmware retains and writes only an
entry that differs, so an activation that changes nothing writes no variable of the firmware. An
entry the firmware refuses, such as for a full NVRAM, is left out with a line that names it. Copies
that no entry uses any more are removed, all of them once the entries start from the boot files,
and the directory of the flavor once it is empty, and every entry of the flavor that no generation
of the list names any more, the single entry `CymenixOS <flavor>` of earlier versions among them.
A machine without EFI variables, such as an installer that writes the disks of another machine,
still receives the copies where it needs them, and the program states in one line that the entries
follow at the next activation.

The part yields as well, for every such flavor, the program `firmware-selection-<flavor>`, which the
bootloader offers in the `firmware_selections` of the channel `bootloader`: it takes the number of a generation,
finds its entry in the firmware by its number and its label, and sets `BootNext` to it, so the next
start, and that one alone, starts that generation through the firmware, which
`cymenixos next <flavor> <generation>` runs.

On every GRUB of UEFI, with or without such a flavor, its program `firmware-entry-removal` removes what
no flavor states any more: every directory below `EFI/cymenixos` and every entry of the firmware
labelled `CymenixOS <flavor> ...` whose flavor no kernel names as a firmware entry, and
`EFI/cymenixos` itself once it is empty. It retains the directory `drivers`, the copies of the drivers
of the firmware that the part `firmware_driver` writes. It reads the entries of the firmware on
every machine that has EFI variables, since entries that start from the boot files leave no
directory below `EFI/cymenixos` behind; a machine without EFI variables removes the directories
alone.

The kernel measures its command line and its initramfs into PCR 9 as it does under GRUB, and the
firmware verifies the kernel against its database of Secure Boot. The initramfs of such a start is
verified by no signature, unlike under a GRUB that checks signatures. The measurement predicts the
start of the newest generation of every such flavor alone, so the sealing of the host key of the
unlocking covers that start, while an older generation of the flavor starts without the unlocking
from afar.

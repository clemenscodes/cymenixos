# Measurement

The part `measurement` of the menu of GRUB of the platform, `boot-measurement`: the program that
predicts the PCR 4 and the PCR 9 of SHA-256 of every entry of the menu, as the menu describes it. It
takes the mount point of the boot files, the path of the menu and the path of the GRUB the firmware
starts, `EFI/BOOT/BOOTX64.EFI` of the installation of the bootloader, and prints one line per start:
PCR 4, PCR 9 and the path of the kernel. An entry whose PCRs equal those of an earlier one, such as
the entry `default` and its twin below `Flavors`, is printed once, and the order puts the newest
generation of every flavor first: the entries of the top level, then the entries of the submenus in
rounds, the first of every submenu, then the second of every one, so a sealing that takes the first
lines alone covers every flavor and its newest generations. PCR 4 replays the events of the firmware
before its first application from the event log of the current start, which it reads from
securityfs, mounting it where it is absent, or else from
`/run/cymenixos/deployment/firmware_measurements`, the log a deployment read on the running machine
before its kexec, since a start through kexec may lose the log of the firmware. After the first
separator of PCR 4 it leaves out every action of the firmware, the `Returning from EFI Application
from Boot Option` and the `Calling EFI Application from Boot Option` again that a boot option adds
when it fails before the one that starts, such as a network card or an empty disk tried first, so
the prediction is that of a start whose first option starts, as a start through `BootNext` always
is, whatever the start it reads failed on first. It then extends the Authenticode hash of GRUB and
of the kernel from `pesign`. PCR 9 extends the SHA-256 of the command
line `BOOT_IMAGE=<kernel> <parameters>` in UTF-16LE with its terminating zero, and the SHA-256 of
the initramfs, as the stub of the kernel measures both. Without an event log, for a GRUB that is no
application of EFI, and for an entry that loads several initramfs files, it fails. It receives as
well `firmware_flavors`, the flavors the firmware starts itself, and `firmware_list_path`, the list
of their generations beside the menu, and prints first, before every entry of the menu, the start of
the newest generation of every such flavor as the firmware makes it, with the initramfs where the
entry of the firmware names it: below the `root` of the file system of the boot files, where
`firmware-file-system` of the part `load_option` names its device for the entry as well, or else at
`\EFI\cymenixos\<flavor>\<digest>.img`, the name the entry gives its copy. PCR 4 replays the events
of the firmware and extends the Authenticode hash of the kernel alone, since no GRUB runs, and PCR 9
extends the
SHA-256 of the command line `<parameters> initrd=<location>` in UTF-16LE without a terminating zero,
as the firmware hands it to the stub, and the SHA-256 of the initramfs. On oro, on 2026-12-10, both
equalled the PCRs of a start through the entry of the firmware, so a sealing that takes the first
lines covers that start as well. The older generations of such a flavor follow the entries of the top
level of the menu, so a sealing with room for them covers a firmware start of an older generation as
well, which a person chooses to go back to, and never displaces a start through GRUB.

The place of the kernel changes neither PCR 4 nor its prediction. The firmware extends PCR 4 with
the Authenticode hash of the image it starts, whatever device and file system it reads it from, and
the drivers through which it reads the boot files, the volume driver and those of EfiFs, are EFI
boot service drivers that it measures into PCR 2, with the certificate that verified each into PCR 7
under Secure Boot. So a kernel that the firmware reads from a volume of LVM through the volume driver
and ext4 through EfiFs, or from vfat on its own, adds the same event to PCR 4 as its copy on the EFI
system partition, and the replay of the events of PCR 4 before the first application leaves the
events of PCR 2 out.

With the argument `start` it prints one line alone, the prediction of the start that runs now:
`firmware` or `grub`, as `/proc/cmdline` names `BOOT_IMAGE` or not, followed by its PCR 4, its PCR 9
and its kernel, or by `unpredicted`. It finds that start by the parameter `init=` of its command
line, which names the generation and the flavor: a start of the firmware among every line of the
list of firmware generations, also an older generation, and a start of GRUB among the entries of
the menu whose kernel is `BOOT_IMAGE`. The part `verification` compares that line with the PCRs of
the start.

Every path of the menu starts with the `root` of the file system of the boot files, such as `/boot@`
for a dataset of ZFS, since GRUB reads the files there; the measurement strips that root to find a
file below the mount point, and measures the command line with the path as GRUB hands it on in
`BOOT_IMAGE`.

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
before its kexec, since a start through kexec may lose the log of the firmware, and extends the
Authenticode hash of GRUB and of the kernel from `pesign`. PCR 9 extends the SHA-256 of the command
line `BOOT_IMAGE=<kernel> <parameters>` in UTF-16LE with its terminating zero, and the SHA-256 of
the initramfs, as the stub of the kernel measures both. Without an event log, for a GRUB that is no
application of EFI, and for an entry that loads several initramfs files, it fails. It receives as
well `firmware_flavors`, the flavors the firmware starts itself, and `firmware_list_path`, the list
of their generations beside the menu, and prints first, before every entry of the menu, the start of
the newest generation of every such flavor as the firmware makes it, with the initramfs at
`\EFI\cymenixos\<flavor>\<digest>.img`, the name the entry of the firmware gives its copy: PCR 4 replays the events of the firmware
and extends the Authenticode hash of the kernel alone, since no GRUB runs, and PCR 9 extends the
SHA-256 of the command line `<parameters> initrd=<location>` in UTF-16LE without a terminating zero,
as the firmware hands it to the stub, and the SHA-256 of the initramfs. On oro, on 2026-12-10, both
equalled the PCRs of a start through the entry of the firmware, so a sealing that takes the first
lines covers that start as well.
# Starts

The part `starts` of the menu of GRUB of the platform, `boot-starts`: the program that names every
start of the menu, which a measured program receives, as the README of `src/core/startup` states.
It knows the menu and nothing of a TPM. It takes the mount point of the boot files, the path of the
menu as the system sees it, such as `/boot/grub/grub.cfg` on a file system of its own as well, and
the path of the GRUB the firmware starts, `EFI/BOOT/BOOTX64.EFI` of the installation of the
bootloader, and prints one line per start, its fields separated by tabulators. A start of GRUB
loads that GRUB and the kernel and hands the stub the command line `BOOT_IMAGE=<kernel>
<parameters>` with its terminating zero; a start of the firmware loads the kernel alone and hands it
`<parameters> initrd=<location>` without one. An entry whose start equals an earlier one, such as the
entry `default` and its twin below `Flavors`, is printed once, and the order puts the newest
generation of every flavor first: the newest generation of every flavor the firmware starts itself,
then the entries of the top level, then the older generations of those flavors, then the entries of
the submenus in rounds, the first of every submenu, then the second of every one, so a sealing that
takes the first lines alone covers every flavor and its newest generations.

It receives as well `firmware_flavors`, the flavors the firmware starts itself, and
`firmware_list_path`, the list of their generations beside the menu, and states the initramfs of
such a start where the entry of the firmware names it: below the `root` of the file system of the
boot files, where `firmware-file-system` of the part `load_option` names its device for the entry
as well, or else at `\EFI\cymenixos\<flavor>\<digest>.img`, the name the entry gives its copy.

With the argument `start` it prints one line alone, the start that runs now, or its kind alone
where it finds none: `firmware` or `grub`, as `/proc/cmdline` names `BOOT_IMAGE` or not, found by
the parameter `init=` of its command line, which names the generation and the flavor, among every
line of the list of firmware generations, also an older generation, or among the entries of the menu
whose kernel is `BOOT_IMAGE`. With `default` it prints the kind of the entry `default` of the menu,
a start of the firmware where that entry runs `bootnext`, and with `directory` the directory of the
menu, where a measured program retains its records.

Every path of the menu starts with the `root` of the file system of the boot files, such as `/boot@`
for a dataset of ZFS, since GRUB reads the files there; the program strips that root to find a file
below the mount point, and states the command line with the path as GRUB hands it on in
`BOOT_IMAGE`. A GRUB that is no application of EFI and an entry that loads several initramfs files
are errors.

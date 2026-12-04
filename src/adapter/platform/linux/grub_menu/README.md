# The menu of GRUB

What every adapter of the bootloader that is a GRUB shares, `grub_libreboot`, `grub_bios` and
`grub_efi`. The platform hands it to the declarations as `platform.grub_menu`, a function of the
core, the ports and the packages of the adapter that calls it, so no adapter imports another.

It yields the settings of a menu of GRUB, its `submenus`, its `appearance` and the
`entry_commands` of every entry, and its `outcome` for a node, its settings and its contributions.
The outcome is the interface of the bootloader, the `formats` of the boot files GRUB reads, ext4,
squashfs, btrfs and vfat, the menu at `/boot/grub/grub.cfg` with its header
and the template of an entry, the files of the boot and the writer of the early archive, beside `menu_search_path`, the path at
which GRUB finds the menu on the file system of the boot files, and the contributions to the
hierarchy: the steps of its part `appearance` and of `platform.early_archive`, as steps of every transition
and as the steps of the boot, so `cymenixos boot` writes the archive of the early files and the
look of the menu before the first start of a generation, even where another system runs it. Every path below the mount
point of the boot files is the `location` of `platform.boot_menu`, so the menu and the writers of
the disks name every boot file the same way.

Its setting `signature` names the `public_keys` of the cards and maybe the `signer`, so the part
`signature` signs the menu and the boot files in the plan `signature` with the card plugged into
the machine, for a GRUB in a flash that checks signatures.

Where the boot files live on a file system of their own, a step of the transition and of the boot
links `boot` in that file system to `.`, so a GRUB that looks for `/boot/grub/grub.cfg` on every
disk, such as the GRUB of a flash, finds the menu there as well.

With a `signature`, only the boot packs the archive of the early files, where the plan `signature`
signs it right after, and an activation leaves it as it is, so no start of the machine changes a
signed file it cannot sign without the card; an early file that an activation creates reaches the
archive at the next `cymenixos boot`.

An entry whose initramfs GRUB refuses, such as for a signature that does not match, loads a
kernel that does not exist after it, which unloads the kernel it loaded, so GRUB never starts a
kernel without its initramfs; the header falls back to the next entries, the older generations, in
their order.

With a `signature`, an activation copies neither the archive of the early files nor the files of
the appearance, such as the font: `cymenixos boot` copies them and signs them right after, since a
copy of an activation would outdate their signatures before the next start.

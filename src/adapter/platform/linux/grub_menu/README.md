# The menu of GRUB

What every adapter of the bootloader that is a GRUB shares, `grub_libreboot`, `grub_bios` and
`grub_efi`. The platform hands it to the declarations as `platform.grub_menu`, a function of the
core, the ports and the packages of the adapter that calls it, so no adapter imports another.

It yields the settings of a menu of GRUB, its `submenus`, its `menu`, its `appearance` and the
`entry_commands` of every entry, and its `outcome` for a node, its settings, its contributions and
the dependencies of the bootloader, of which it reads the theme and the monospace font of the
default flavor for its `appearance`, each through the concern of its port with the exception the
appearance states. The outcome is the interface of the bootloader, the `formats` of the boot files
GRUB reads, ext4, squashfs, btrfs, vfat and zfs, the `pool_compatibilities`, `grub` for a pool of
zfs, whose features GRUB reads, the menu at `/boot/grub/grub.cfg` with its header
and the template of an entry, the files of the boot and the writer of the early archive, beside `menu_search_path`, the path at
which GRUB finds the menu on the file system of the boot files, and the contributions to the
hierarchy: the steps of its part `appearance` and of `platform.early_archive`, as steps of every transition
and as the steps of the boot, so `cymenixos boot` writes the archive of the early files and the
look of the menu before the first start of a generation, even where another system runs it. Every path below the mount
point of the boot files is the `location` of `platform.boot_menu`, so the menu and the writers of
the disks name every boot file the same way.

Its setting `menu` states the entries of the header and the fallback. Where its caller asks for
the `firmware_setup`, as `grub_efi` does, and `menu.entries.firmware_setup.presence` is
`inclusion`, the default, the header states the entry of the `title` of that setting, `Firmware
setup` by default, after the submenus, which opens the setup of a firmware of UEFI through
`fwsetup` and otherwise prints that there is none and returns to the menu. After them, where
`menu.entries.restart.presence` is `inclusion`, the default, the header states the entry of its
`title`, `Restart` by default, which restarts the machine. Every index of `default` and `fallback`
counts the submenus, the setup and `Restart`, so the first entry of a generation stays the default,
and the setup is reachable on every machine whose firmware takes no key during its start.
`fallback` names the `menu.fallback.depth` entries after the default, nine by default, and
`Restart` last where the menu has it, and the GRUB of the packages skips a number past the last
entry and a submenu, so a start whose entries all fail ends in a restart instead of the menu, which
GRUB shows without its timeout after a failed start, and a machine never waits there unreachable.
A menu without `Restart` and without a depth states no `fallback` at all.

The menu of a machine nests its entries: the entry `default` starts the newest generation of the
default flavor, and the submenu `Flavors` contains a submenu for every flavor with every generation of
that flavor, newest first, each with the identifier `<flavor>-<ordinal>`. The selection after the
header sets `default` to that entry and keeps `fallback`, whose numbers reach the newest entry of
every other flavor at the top level and then `Restart`, then reads `next_entry` from the environment block `grubenv`
beside the menu, or on a machine with an EFI system partition at `EFI/cymenixos/grubenv` there,
on the device GRUB started from, which `start.cfg` of the core image names `loader_device`, with
`load_env --skip-sig`, which takes that one variable even where GRUB checks
signatures, so an unsigned block lets choose only among the signed entries. Where `next_entry`
names an entry, such as `flavors>eac>eac-16`, which `cymenixos next eac 16` writes, GRUB starts
that entry once, falling back to the entry `default` first, empties `next_entry` and writes the block back with `save_env`, where its disk
admits the write of GRUB, so the start after it is the default again. GRUB writes FAT, ext4 and,
through `foreign_code/grub-linear-volume-write.patch` of the packages, a linear volume of LVM, so
on a machine with an EFI system partition, and on a machine of Libreboot whose `/boot` is ext4 on
a volume of LVM, GRUB itself spends the entry before it starts it, and an entry whose kernel never
reaches its system is not started again. GRUB writes onto no pool of ZFS, no subvolume of btrfs
and no volume of LVM with copies or stripes, so the step `boot_environment` of the start of the machine, the program
`boot-environment`, writes the empty block over the file as well, which makes the entry of
`cymenixos next` last for one start wherever the system starts. It writes only where the directory of the menu exists, so a machine without
boot files, such as the system in memory of a deployment, whose writer removes them, starts all the
same instead of ending its start in the rescue at that step. It follows
the mount of the boot files in the start, or the activation alone where the `mount_plan` of the
file system of the boot files is `initramfs`, as for a dataset of ZFS. The core
image of GRUB contains `loadenv` for both commands. The boot writes the block of 1024 bytes empty, and the signature
of the boot leaves it out.

It receives the `measured_programs` of other ports and runs each in the plan `signature` with the
path of its measurement, `boot-measurement`, which prints for every entry of the menu the PCR 4 and
the PCR 9 of SHA-256 that its start measures, in hexadecimal, and the path of its kernel. PCR 4
replays the events of the firmware before its first application from the event log of the current
start, then extends the Authenticode hash of `EFI/BOOT/BOOTX64.EFI` of the installation of the
bootloader and of the kernel, from `pesign`, and PCR 9 extends the SHA-256 of the command line
`BOOT_IMAGE=<kernel> <parameters>` in UTF-16LE with its terminating zero and of the initramfs, as
the stub of the kernel measures them. An entry that loads several initramfs files, and a GRUB that
is no application of EFI, are errors, since their measurement is not predicted. It receives the
`firmware_entries` of the kernels, each the name of a flavor, and runs for each, in the same plan
after the signature, its part `firmware_entry`, which places every generation of that flavor as an
entry of the firmware, started from the boot files where the firmware reads them and from copies on
the EFI system partition otherwise. The menu states `firmware`: the generations of
such a flavor keep their place in the submenu of the flavor, and each runs `bootnext <number>`
first, so GRUB sets `BootNext` to the entry of that generation and restarts, and the firmware starts
it once; `BootOrder` keeps GRUB. Where `bootnext` cannot, since the firmware has no such entry, as
after an installation that wrote none, or refuses `BootNext`, it prints one line why and the entry
goes on as every other entry does: it loads the kernel and the initramfs of the same generation
with the same parameters through GRUB. `bootnext` notes the number it hands to the firmware in the
variable `CymenixOSBootNext` of the vendor `6c2f5d1e-8a3b-4c7d-9e2f-1a5b7c9d3e4f` before it sets
`BootNext`, and every start of a machine with such a flavor removes that variable in its step
`firmware_attempt`, once the step `firmware_variables` of the hierarchy mounted efivarfs. Where
GRUB finds it still naming the same entry, the firmware did not start that entry, such as an entry
whose disk moved to another place on the bus or whose copy is gone, so `bootnext` removes it,
prints one line and the entry starts through GRUB, instead of handing the broken entry to the
firmware at every start without end. So the entry of a firmware flavor never strands the machine
in the menu, even where the keyboard is dead at that point, as under the Fast Boot of MSI. The
measurement predicts that start through GRUB as well. The number of a generation is the block of
its flavor, 192 plus the first byte of the sha256 of the name of the flavor modulo 48, followed by
the number of the generation modulo 256, and two flavors in one block are an error at
`firmware_entries`. A GRUB without that partition, as `grub_bios` and `grub_libreboot`, refuses
every firmware entry with an error at `firmware_entries.<flavor>`. A machine with early files
refuses every firmware entry as well: the firmware hands the kernel one initramfs through
`initrd=`, never the archive of early files, so a firmware start would lack every early file, such
as a key of the unlocking, without a word.

Where it receives `measured_programs`, its part `verification` adds the step `boot_verification`
to every start, which compares the PCRs of the start with their prediction and records the
result beside the menu, and the step `boot verification check` to the plan `signature` after every
measured program, which fails a transition whose next default start is of a kind whose prediction
failed on this machine with the same measurement, as the README of that part states.

It receives the `file_systems` of the file systems, and `file_reading` takes the one at the mount
point of the boot files: its `root`, the path of that mount point in the syntax of GRUB, such as
`/boot` for a subvolume of btrfs or `/boot@` for a dataset of ZFS, starts every path of the menu,
the kernel and the initramfs of every entry through the template, the menu that the core image
searches, which the outcome names as `menu_search_path` beside `menu_search_hint`, the name GRUB
gives the device of that file system, and `menu_search_identity`, the identity the file system
declares, by which the core image finds it. A file system of the boot files that declares no
identity is an error of `menu_search_errors`, which `grub_bios` and `grub_efi` refuse, since GRUB
would take the first menu on any disk; boot files outside every declared file system, as on an
optical disc, are no error. Its root also starts the paths of the environment block and the files of the appearance, so GRUB reads its boot files on
every file system it reads, ext4, btrfs, vfat, squashfs and zfs. Where it has an EFI system
partition, it runs its part `firmware_driver` in the plan `signature`: the drivers of that file
system go to `EFI/cymenixos/drivers` before the signature, which
signs them with GRUB and the kernels, and become entries `Driver####` of the firmware after it, so
the entries of the firmware start every generation from the boot files themselves. Its part
`load_option` names the files and writes the variables for both parts. A GRUB without that
partition has no such part.

Its setting `signature` names the `public_keys` of the cards and maybe the `signer`, so the part
`signature` signs the menu and the boot files in the plan `signature` with the card plugged into
the machine, for a GRUB in a flash that checks signatures.

Where a bootloader for UEFI hands it the keys of Secure Boot of the signature of the start, its part
`enrollment` writes `db`, `KEK` and `PK` into the firmware in the plan `signature` while the
firmware is in Setup Mode.

Where the boot files live on a file system of their own, a step of the transition and of the boot
links `boot` in that file system to `.`, so a GRUB that looks for `/boot/grub/grub.cfg` on every
disk, such as the GRUB of a flash, finds the menu there as well. FAT knows no link, so on vfat the
step leaves the link out and says so, and GRUB finds the menu through the identity of the file
system.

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

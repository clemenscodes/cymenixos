# The menu of GRUB

What every adapter of the bootloader that is a GRUB shares, `grub_libreboot`, `grub_bios` and
`grub_efi`. It is the part `menu` of the family `grub`, a function of the core, the ports and the
packages that the family applies, which every adapter of GRUB reads from `cymenixos.tree.families`, so no adapter imports another.

It yields the settings of a menu of GRUB, its `submenus`, its `menu`, its `appearance` and the
`entry_commands` of every entry, and its `outcome` for a node, its settings, the `boot_values` of the channel `boot`
and the dependencies of the bootloader, of which it reads the theme and the monospace font of the
default flavor for its `appearance`, each through the concern of its port with the exception the
appearance states. The outcome is the `work` of the bootloader, which every adapter of GRUB offers in the channel `bootloader`, the `formats` of the boot files
GRUB reads, ext4, squashfs, btrfs, vfat and zfs, the `pool_compatibilities`, `grub` for a pool of
zfs, whose features GRUB reads, the menu at `/boot/grub/grub.cfg` with its header
and the template of an entry, the files of the boot and the writer of the early archive, beside `menu_search_path`, the path at
which GRUB finds the menu on the file system of the boot files, and the `phases` of its work,
each a list of invocations: the invocations of its part `appearance` and of `platform.early_archive`
in the phases `transition` and `boot`, so `cymenixos boot` writes the archive of the early files and the
look of the menu before the first start of a generation, even where another system runs it. Every path below the mount
point of the boot files is the `location` of `platform.boot_menu`, so the menu and the writers of
the disks name every boot file the same way.

Its setting `menu` states the entries of the header and the fallback. Where its caller asks for
the `firmware_setup`, as `grub_efi` does, and `menu.entries.firmware_setup` is not `null`, its
default being `{ }`, the header states the entry of the `title` of that setting, `Firmware
setup` by default, after the submenus, which opens the setup of a firmware of UEFI through
`fwsetup` and otherwise prints that there is none and returns to the menu. After them, where
`menu.entries.restart` is not `null`, its default being `{ }`, the header states the entry of its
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
and no volume of LVM with copies or stripes, so the program `boot-environment` in the phase `start`
of the machine writes the empty block over the file as well, which makes the entry of
`cymenixos next` last for one start wherever the system starts. It writes only where the directory of the menu exists, so a machine without
boot files, such as the system in memory of a deployment, whose writer removes them, starts all the
same instead of ending its start in the rescue there. Since the phases of the bootloader run after
every mount of the start, it finds the boot files mounted, whether the start or the initramfs mounts
them, as for a dataset of ZFS. The core
image of GRUB contains `loadenv` for both commands. The boot writes the block of 1024 bytes empty, and the signature
of the boot leaves it out.

It receives the `measured_programs` of other ports and runs the `sealing` of each first in the phase
`signature` with the path of the program of its starts, `boot-starts` of its part `starts`, which
prints for every start of the menu what that start loads and what its stub measures, as the README
of `src/core/startup` states, so the measured program predicts the registers of the TPM itself and
the menu knows no TPM. An entry that loads several initramfs files, and a GRUB that is no
application of EFI, are errors of that program, since their starts are not predicted. It receives the
`firmware_entries` of the kernels, each the name of a flavor, and runs for each, in the same phase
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
`BootNext`, and every start of a machine with such a flavor removes that variable through the
program `firmware-attempt` in the phase `start` of the bootloader, which follows the phase `start`
every flavor offers, in which the firmware platform `uefi` mounts efivarfs. Where
GRUB finds it still naming the same entry, the firmware did not start that entry, such as an entry
whose disk moved to another place on the bus or whose copy is gone, so `bootnext` removes it,
prints one line and the entry starts through GRUB, instead of handing the broken entry to the
firmware at every start without end. So the entry of a firmware flavor never strands the machine
in the menu, even where the keyboard is dead at that point, as under the Fast Boot of MSI. The
program of the starts states that start through GRUB as well. The number of a generation is the block of
its flavor, 192 plus the first byte of the sha256 of the name of the flavor modulo 48, followed by
the number of the generation modulo 256, and two flavors in one block are an error at
`firmware_entries`. A GRUB without that partition, as `grub_bios` and `grub_libreboot`, refuses
every firmware entry with an error at `firmware_entries.<flavor>`. A machine with early files
refuses every firmware entry as well: the firmware hands the kernel one initramfs through
`initrd=`, never the archive of early files, so a firmware start would lack every early file, such
as a key of the unlocking, without a word.

Where a measured program states its `verification`, the menu adds an invocation of it to the phase
`start`, after the environment block, with the program of the starts and `start`, and an invocation
to the end of the phase `signature`, after every sealing, with the program of the starts and
`check`, as the README of that program states.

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
partition, it runs its part `firmware_driver` in the phase `signature`: the drivers of that file
system go to `EFI/cymenixos/drivers` before the signature, which
signs them with GRUB and the kernels, and become entries `Driver####` of the firmware after it, so
the entries of the firmware start every generation from the boot files themselves. Its part
`load_option` names the files and writes the variables for both parts. A GRUB without that
partition has no such part.

Its setting `signature` names the `public_keys` of the cards and maybe the `signer`, and its part
`signed_files` hands the boot files and the menu to the program `file` of the `signing` of the port
`system.startup.signature` in the phase `signature`, for a GRUB in a flash that checks signatures; a
`signature` without that port is an error at `signature`. Where `grub_efi` hands it the program
`image` of that signing, the same part signs every program of EFI of the boot, and the work
states that program as `efi_signature`, and `card_signature` is true where the program `file`
signs with cards. Its settings state the `files` of the boot structures of
the platform, the `directory` and the `mount_point` of the boot files, which every adapter of GRUB
takes as its own setting `files`.

Where a bootloader for UEFI hands it the keys of Secure Boot of the signature of the start, its part
`enrollment` writes `db`, `KEK` and `PK` into the firmware in the phase `signature` while the
firmware is in Setup Mode.

Where the boot files live on a file system of their own, an invocation of the phases `transition`
and `boot` links `boot` in that file system to `.`, so a GRUB that looks for `/boot/grub/grub.cfg` on every
disk, such as the GRUB of a flash, finds the menu there as well. FAT knows no link, so on vfat the
invocation leaves the link out and says so, and GRUB finds the menu through the identity of the file
system.

With a `signature`, only the boot packs the archive of the early files, where the phase `signature`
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

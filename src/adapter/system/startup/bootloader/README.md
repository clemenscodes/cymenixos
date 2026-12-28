# Bootloader

The port `system.startup.bootloader`: the program the firmware starts, which offers every flavor of
every generation and starts the default flavor of the newest one where nobody chooses. Its settings
are `menu.timeout`, the time the menu waits, and `files.retention`, the count of the newest
generations a transition always retains, 3 by default. It depends on the collection of the flavors,
for the default flavor, and every bootloader on the theme and the monospace font of every flavor,
so it gives its menu the look of the default flavor.

The port states no interface: its menu, its boot files and its installation are paths and
programs of a system. Every adapter for Linux states where it retains its boot files in its own
setting `files`, the structure `files` of `cymenixos.linux.structures.boot`, the `directory` of the
boot files, `/boot/cymenixos` by default, and the `mount_point` of the volume that contains them,
`/` by default, and offers what follows in the channel `bootloader` of the interface `linux`, which
the init of every flavor, the disks, the flash and the platform read. It receives the early files of
the start, and it offers its `phases`, the `activation_phases` of the core, the lists of invocations
that the init of every flavor runs in the phases of its activation, switch, boot and signature
after those its flavor offers, the `menu`, its `path`, its `header` and the `entry_template` of an entry,
which the transition fills for every flavor, and maybe the `group_template` of a group of entries,
the `selection_template` that chooses the entry to start, and the `environment`, the file the
bootloader reads at its start, with its `template`, its `size` and its `filler`, into which
`cymenixos next` writes the entry of the next start, and the `firmware` of the menu, for a bootloader
whose flavors the firmware starts itself, with the `entry_template` of their generations, whose
`@boot_index@` the transition fills, the `flavors` with the high byte of the numbers of each, and
the `list_path` of the list of their generations that the transition writes beside the menu, the boot `files` with their `directory` and
`mount_point`, the `formats` of the file systems it reads its boot files from, the
`pool_compatibilities`, for a format whose pool the bootloader reads only with a compatibility of
its features, that compatibility, and its
`installation`, and its `firmware_selections`, for every flavor the firmware starts itself, the
program that chooses the entry of a generation of that flavor in the firmware for the next start,
with the number of the generation as its argument, which the boot record of the flavor names as its
`firmware_selection` and `cymenixos next` runs.
`installation.disk` is the program that writes the code of the bootloader for the BIOS onto a disk,
or none where the firmware starts the bootloader otherwise, as Libreboot starts its payload. The
image of a disk and the installation onto a real disk run it with the disk, the first sector and the
sectors of its BIOS boot partition and the number of that partition, or with the gap before the
first partition of a disk of MBR and no number; it states its `tool`, the `pool` and the
`partition` it fills, none for that gap. `installation.efi_system` is the `tree` that belongs on
the EFI system partition the bootloader names, such as `EFI/BOOT/BOOTX64.EFI`, with its `pool`,
its `partition` and the `mount_point` of its file system, on every disk of that pool, and
`installation.boot_tree` the tree that belongs below the mount point of the boot files, each none
where the bootloader needs none. `installation.optical_disc` is the image of the code of the
bootloader that the firmware loads from an optical disc through El Torito without emulation, or none
where the bootloader starts from no optical disc. The optical image writes it on the disc and names
it as the image the firmware loads. Where it received early files, its interface states the
`early_archive`: its `path` on the machine and its `writer`, the program that writes their archive
below the directory it receives, so the writer of a disk writes the archive the first start reads,
as the transition writes it at every later start. Every field this page names below `files`,
`installation`, `early_archive` and `payload` belongs to that channel.

It receives the `measured_programs` of other ports, which a bootloader that names the starts of its
menu runs once it has written its menu, the `sealing` of each with the program of its starts as its
argument and the `verification` at every start and after every sealing, such as the programs that
seal the host key of an endpoint in the TPM, as the README of `src/core/startup` states.

It receives the `file_systems` of the file systems, one for every mount point, with its `root` in
the syntax of the readers of GRUB and the drivers of UEFI through which the firmware reads it. A
bootloader names its boot files by the root of the file system at the `mount_point` of its `files`,
and a bootloader that the firmware of UEFI starts loads its drivers, so the firmware reads the boot
files itself, as the menu of GRUB does for `grub_efi`. A bootloader of another firmware ignores the
drivers.

It receives the `growths` of other ports, the programs that grow the volume of the boot files, such
as `volume-growth-system-boot-files` of `platform.volume_growth` for a volume with a rule of
growth, and states them with its `files`, so `boot.json` names
them. Before a transition writes boot files, it computes the bytes the files it lacks need, each
file named by its path in the store, so a kernel is on the volume once however many generations name
it. Where they do not fit, it removes the files no generation of the menu names any more, where that
suffices, else it runs the growths with the mount point of the boot files, else it leaves out the
oldest generation its `retention` does not retain, and where nothing makes them fit it refuses before
it removes, writes or adds anything.

It offers a `payload` in the channel `bootloader`, none by default, where the bootloader lives in the flash of the
firmware instead of the disk: the `kernel`, the `initramfs` and the `command_line` that the flash
starts, as `linux_unlocker` states them for the flash of coreboot.

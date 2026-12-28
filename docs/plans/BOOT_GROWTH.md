# Boot files that grow with the disk

A working note, which decides nothing. The decisions of the owner, of 2026-12-10, it rests on:

- The location of the kernels of every generation grows until the disk is physically full: "der ort,
  auf dem die kernel für die generations liegen, muss unbegrenzt wachsen, bis physisch kein platz
  mehr auf der platte ist." No generation of a flavor the firmware starts is left out for room on
  the EFI system partition, which contains no kernel.
- One group of LVM follows the EFI system partition over the rest of the disk, with the volume
  `files` for `/boot` and the volume `vault`, encrypted, with a subpool of ZFS and its volumes
  `root`, `nix` and `persist`. Free extents stay free, and both volumes grow into them.
- A volume states what a partition states: its `encryption`, and below it a file system or a
  subpool. Its `growth` takes no `limit` where it grows until its group is full. The volumes of a
  subpool below a volume are the same port, nested to any depth: `subpool.volumes.(volume)` is
  defined once, and a volume names `subpool` again, as in
  `pools.(pool).partitions.(partition).subpool.volumes.(volume).subpool.volumes.(volume)`.
- The format of `/boot` is free: every file system declaration names the driver of UEFI that reads
  it, those of efifs for zfs, btrfs and ext4, none for vfat, which the firmware reads itself. oro
  takes vfat, which grows while unmounted during the transition.
- A driver of UEFI of its own, in Rust, in the repository `volume-driver`, shows every linear
  volume of LVM to the firmware as a block device, so the entries of the firmware start every
  generation from `/boot` itself, without a copy on the EFI system partition.

## Stages

1. The module system takes recursive ports: a port below a port names an ancestor port, so
   `subpool` below `volumes.(volume)` is the port `subpool` again, to any depth, and a
   placeholder such as `(volume)` repeats along a path: the entries of an instance are a path,
   and it knows every level above it.
2. Storage: `encryption` and `subpool` of a volume; the unlocking receives encrypted locations, a
   partition or a volume, keyed by location; `storage.json` and the walk of the installation in Rust
   settle a volume as they settle a partition; root and persistence name a location of any depth.
3. Growth: `limit` optional; every layer states its `growth` (lvextend, `cryptsetup resize`,
   `zpool online -e`, `resize2fs`, `btrfs filesystem resize`, and for vfat unmount, `fatresize`,
   mount), and the growth of a volume runs the chain of the layers above it.
4. A gate that installs and boots the layout of stage 2 once, as `docs/GATES.md` allows. It also
   covers every format of `/boot` that the firmware reads, vfat, ext4, btrfs and zfs, each on a
   partition and on a volume of LVM, eight variants. The owner allows one virtual machine per
   firmware and one per disk, each started once, so a variant needs no machine of its own: what a
   boot proves is that the firmware loads the drivers of `Driver####` and reads a file through them,
   and one start can prove that for every variant on one disk at once. The proposal is two machines
   of UEFI under OVMF, each started once:
   - one disk: the EFI system partition, then a partition each of vfat, ext4, btrfs with a
     subvolume `boot` and a pool of ZFS of one vdev with a dataset `boot` and the compatibility
     `grub`, then a physical volume of LVM with a volume each of the same four formats. `/boot` is
     the volume of ext4 on LVM, the layout of oro. Every other file system contains a marker file at
     the path the root of its record names. The generation adds a probe `Boot####` that starts the
     shell of UEFI from the EFI system partition once, through `BootNext`, whose startup script
     reads the marker of every file system through the drivers the firmware loaded, prints each to
     the serial console, and then starts the kernel of the newest generation of a flavor of the
     firmware by the path of its own `Boot####`, so the same start also proves the entry. The check
     counts eight markers and the start of the machine.
   - three disks: a pool of ZFS with `raidz1` across a partition on every disk, a dataset `boot` of
     the compatibility `grub` as `/boot`, and the root in the same pool, so the start proves that
     EfiFs with its patch finds every vdev and reads a file a single disk cannot reconstruct, and
     GRUB reads its menu from the dataset as well.
   Neither machine needs Secure Boot; a third machine with the keys enrolled would prove the
   signature of the drivers, and the owner decides whether that is worth a start of its own.
5. Firmware: efifs as a package of the platform; a driver per format; `Driver####` of the driver
   of LVM and of the format of `/boot`, signed in the plan `signature`; `Boot####` of every
   generation of a flavor of the firmware with the path of the volume and of its files on `/boot`;
   the copies on the EFI system partition removed.
6. oro: the new layout, installed anew on its SSD.

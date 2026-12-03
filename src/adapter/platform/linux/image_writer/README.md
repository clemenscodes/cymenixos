# Image writer

What the adapters of `system.storage.disks` that write an image of the first generation share,
`image` and `optical_image`, so each keeps only its format. The platform hands it to the
declarations as `platform.image_writer`, a function of the core and the packages of the adapter
that calls it.

- `root` takes the dependencies of the disks and yields the root that the storage states: the
  names of its pool and its partition, its volume, its pool, whether the pool has the partition,
  the record of the partition, its file system, or `null`, the interface of its subpool where the
  root is a volume, or `null`, and its `encryption`, the `writer` of the unlocking where the
  unlocking opens the root partition, or `null` where the partition is plaintext.
- `volume_error` yields the mismatch of a root on a volume of a subpool, for a writer that writes
  no subpool.
- `errors` takes that root, the errors of the containers of the root, of the format of the adapter
  and of its medium, and yields them in one order: the errors of the containers first, a root
  partition without a file system a `file_system_absence`, then the errors of the format, and a
  pool of the root without a disk a `disk_absence` before the errors of the medium.
- `disk` yields the record of the first disk of the pool of the root with its file and its medium.
- `text` yields the start of the writer: it takes the generation as its first argument and a file
  of paths of the store as its optional third, and it creates the root with the mount points of the
  system, copies every path of that file into its store and, where a file `registration` is
  beside it, as `closureInfo` of nixpkgs writes it, registers those paths in the database of Nix
  of the root with `nix-store --load-db`, so the machine knows its store and no collection of
  garbage deletes a path of it, copies the kernel and the initramfs of
  every flavor below the boot directory, writes the menu of `platform.boot_menu` with the name and
  the path of the generation, and links the generation as the first generation of the profile
  `/nix/var/nix/profiles/cymenixos`. The adapter names where the boot files go, `boot_root`, how a
  path of the system becomes a path there, `boot_location`, and the text of its format, which
  follows.

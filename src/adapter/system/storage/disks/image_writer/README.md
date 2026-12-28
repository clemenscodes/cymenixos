# Image writer

What the adapters of `system.storage.disks` that write an image of the first generation share,
`image`, `optical_image` and `memory_image`, so each retains only its format: the family
`image_writer` beside them, which each reads from
`cymenixos.tree.families."system/storage/disks/image_writer"`.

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
  system. Unless `store_copy` is false, as for an image in memory, which retains nothing below
  `/nix`, it copies every path of that file into its store unless the variable
  `STORE_SUPPLY` is `image`, as for a gate that reads its store from an image of its own.
  Where a file `registration` is beside it, as `closureInfo` of nixpkgs writes it, it registers
  those paths in the database of Nix of the root with `nix-store --load-db`, so the creation
  below finds the closure of the generation and a machine with a store knows it and no collection
  of garbage deletes a path of it; an image without a copy of the store removes that database once
  the packages are written. It then writes every package of the
  generation below `/usr/lib` of the root and the tree of every flavor by running
  `cymenixos hierarchy --contents` of the generation inside the root, which copies alone and leaves
  owners and modes to the deploy, in a namespace of its own with the store of the build bound into
  the root where the root retains no copy of it, so the first start of the machine finds the
  hierarchy written, and reads the location of the generation with `cymenixos hierarchy --location`. It
  copies the kernel and the initramfs of every flavor below the boot directory, writes the menu of
  `platform.boot_menu` with the name of the generation and its location, so every entry starts the
  activation below `/usr/lib`, and links the generation as the first generation of the profile
  `/nix/var/nix/profiles/cymenixos`. The adapter names where the boot files go, `boot_root`, how a
  path of the system becomes a path there, `boot_location`, and the text of its format, which
  follows.

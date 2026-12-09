# Copy installation

Boots an installer in QEMU that installs a target of UEFI onto a blank disk with
`--copy <directory>:/var/lib/kept/repository`, a directory with a `.git` that belongs to the
identifier 1000 and the group 100. Its root is the subvolume `root` of btrfs, created anew at every
start as on a machine whose root resets, its store on the subvolume `nix`, and it keeps `/var/lib/kept` through the persistence
`bind_mount` on the subvolume `persist`, so the installation must mount that persistence below its
root before it copies, and the copy must keep its owner. The target then boots alone through OVMF,
and fails unless the copy is below `/persist`, shows at its path and belongs to 1000:100.

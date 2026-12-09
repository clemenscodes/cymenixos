# Copy installation

Boots an installer in QEMU that installs a target of UEFI onto a blank disk with
`--copy <directory>:/home/owner/kept/repository`, a directory with a `.git` that belongs to the
identifier 1000 and the group 100, as on a client whose person has the group `users`. Its root is
the subvolume `root` of btrfs, created anew at every
start as on a machine whose root resets, its store on the subvolume `nix`, an account `owner`, and
it keeps `/home/owner/kept` through the persistence
`bind_mount` on the subvolume `persist`, so the installation must mount that persistence below its
root before it copies, and the copy must belong to the account whose home contains it, with its
own group, whatever identifiers the client gave it. The target then boots alone through OVMF,
and fails unless the copy is below `/persist`, shows at its path and belongs to `owner:owner`.

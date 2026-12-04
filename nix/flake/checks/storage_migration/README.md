# Storage migration

Boots an installer in QEMU with two empty disks of a target machine of UEFI: the disk `target`
with the pool `system`, its EFI system partition, a root of ext4 and a partition `data` encrypted
by a passphrase with btrfs at `/data`, and the disk `spare` with the pool `spare`, an ext4 at
`/notes`, a plaintext ext4 at `/secrets` and an ext4 at `/archive`. The installer installs the
target with `data` and `archive` of 512 MiB each and writes a file onto `/notes` and `/secrets`,
then takes the generation of the same machine with both partitions of 1 GiB, `/notes` of btrfs
and `/secrets` encrypted, changes of the class `migration`, which keep everything.

`cymenixos migrate --plan` and `cymenixos install` with it end with the status 7, `cymenixos
migrate` without `--confirmation` and without a terminal with 2, and `cymenixos migrate
--confirmation` grows the tables of both disks, the LUKS of `data` with the btrfs inside
it and the ext4 of `archive`, converts the ext4 of `/notes` to btrfs with `btrfs-convert`, and
encrypts the ext4 of `/secrets` in place with `cryptsetup reencrypt`, after which `plan` ends with
0, both grown file systems have at least 900 MiB, `/notes` is btrfs with its file and `/secrets`
opens as LUKS with its file. The installer then installs the generation of the migrated machine
onto the storage that is there with `cymenixos install`.

The gate then boots the target disk alone through OVMF and fails unless its console shows
`cymenixos login:` within 20 seconds from the start of QEMU, the start of the installer within 20
seconds and its migration within 300 seconds more.

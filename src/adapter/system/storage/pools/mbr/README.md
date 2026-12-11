# MBR

The adapter `mbr` of the port `system.storage.pools.(pool)`: a master boot record on every disk of
the pool, through `platform.pool_layout`, for a firmware that cannot start a disk of GPT and for a
disk that already contains a system on MBR. It permits what MBR expresses and nothing more: four
partitions are primary, and from the fifth on the fourth slot is an extended partition and every
further partition a logical one inside it, numbered from 5. The table addresses at most 2^32
sectors, 2 TiB with sectors of 512 bytes, and `cymenixos` refuses a partition beyond that
with the reason and the pool `gpt` as the way out.

The signature of every disk is a digest of its serial and the name of its pool, and the identifier
of a partition is that signature and its number, `SSSSSSSS-NN`, which the kernel states as
`PARTUUID`. Since a new table brings its own signature and renames every partition, a foreign
partition on a pool `mbr` is an error. Every partition states its type byte, such as `83` for the
data of Linux or `ef` for an EFI system partition. A GRUB for the BIOS needs no partition here: it
keeps its core in the gap before the first partition, so `grub_bios` names the pool alone, without
a partition.

Its interface states the table of every disk, as `gpt` does. The entries of the firmware name no
partition of MBR, since `firmware-device-path` of the menu of GRUB refuses a partition without GPT,
so boot files on a disk of MBR reach the firmware through copies on the EFI system partition.

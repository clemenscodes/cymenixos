# Firmware of a pool

The port `system.storage.pools.(pool).firmware`: the firmware that can start the disks of a pool.
Which firmware starts a disk is a property of the disk, since only what is on the disk decides it,
so it belongs to the pool that owns the disk, never to the machine. Its interface states the
`partitions` that its firmware needs on every disk of the pool beside the partitions the owner
states, each with its name, its kind, its size and the file system it has, if any. The owner
states no such partition: the pool places them before every partition of the owner, in the order
of the firmware, so no adapter ever recognizes one by its mount point.

| Adapter | Partitions |
|---|---|
| `bios` | `bios_boot`, 1 MiB without a file system, into which a bootloader for the BIOS writes its core |
| `uefi` | `efi_system`, the EFI system partition, 300 MiB of FAT32 mounted at `/efi` |
| `hybrid` | both, so the BIOS and UEFI each start the disk |

The EFI system partition contains only content of constant size, the program of the bootloader
and its configuration, and never a kernel, so it never fills up. 300 MiB meet what Windows requires
of an EFI system partition on disks with sectors of 512 and of 4096 bytes, and `/efi` is where the
Boot Loader Specification mounts it when another storage contains `/boot`.

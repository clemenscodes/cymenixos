# UEFI

The adapter `uefi` of the port `system.storage.pools.(pool).firmware`: a pool whose disks UEFI
starts. It adds the EFI system partition `efi_system` to every disk of its pool: 300 MiB of FAT32,
which the adapter `vfat` of the platform formats and the machine mounts at `/efi`. UEFI reads only a
FAT file system of a partition of this type, so the partition contains the program of the bootloader
and its configuration alone, content of constant size, and never a kernel. The kernels stay below
`/boot` on storage that grows with its pool.

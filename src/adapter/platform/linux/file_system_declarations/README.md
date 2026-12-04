# The declarations of the file systems

What the adapters of a format share, whether the file system is on a partition or on a volume of
a subpool: `ext4`, `btrfs` and `vfat`, each with its receivers and its implementation, and `btrfs`
with its settings. The platform hands them to the declarations as
`platform.file_system_declarations`, a function of the core, the ports and the packages of the
adapter that calls it, so the adapter of a volume never imports the adapter of a partition. A pool
calls `vfat` itself for the EFI system partition that its firmware adds, since no partition of the
owner names it.

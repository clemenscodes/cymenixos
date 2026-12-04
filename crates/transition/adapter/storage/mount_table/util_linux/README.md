# transition_adapter_storage_mount_table_util_linux

The adapter of the port `mount_table` that reads and changes the mounts with the programs of
util-linux. A path is a mount point where `mountpoint --quiet` ends with 0, and it is none where
the status is 32 or the path does not exist. The EFI system partition is mounted with
`mount --types vfat` on a directory the adapter creates with the mode 0700 first. A single mount
is released with `umount`, and a tree of mounts with `umount --recursive` where its root is a
mount point. Every program that ends with an error yields an error with its invocation, its status
and its standard error.

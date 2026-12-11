# The identity of a file system

What the declarations of `ext4`, `btrfs` and `vfat` share for the identity a file system declares:
the setting `uuid` of ext4 and btrfs and the setting `volume_identifier` of vfat. Its `errors` take
the name of the adapter, the name of the setting and its value, and refuse a value of the wrong
form with an error at that setting: a UUID in lowercase, as blkid reports it, such as
`3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b`, or a volume identifier of vfat in uppercase, such as
`1A2B-3C4D`. No identity is no error here: the bootloader that searches the file system by its
identity refuses its absence. Its `boot_identity` turns a declared value into the
`file_system_identity` of `src/core/startup` of the kind `uuid`, by which GRUB finds the file
system on any disk, and no value into none.

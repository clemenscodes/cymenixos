# Signature probe

The program `signature-probe` that the installation of every layer of the storage shares to find
what a device contains now. It takes a device and the format the layer expects, such as `ext4`,
`crypto_LUKS`, `LVM2_member` or `gpt`, reads the signatures of the device through
`blkid --probe`, the type of a file system or a container before the type of a partition table,
and ends with the status of `installation_status` of `src/core/storage`: the conformity where the
device contains that format, the vacancy where it contains no signature, or only the entry of its
partition that blkid reports for every partition, and the contradiction,
with a log line that names the format it found, where it contains another one. Where its caller
names a third argument, the identity the file system declares, such as the UUID of ext4 or the
volume identifier of vfat, a device of that format with another identity ends with the migration,
with a log line that names both, so the migration of the layer gives it the declared identity and
GRUB finds it by that identity. A device blkid
cannot read is an error. It is a function of the core and the packages of the adapter that calls
it.

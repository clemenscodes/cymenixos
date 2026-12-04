# Signature probe

The program `signature-probe` that the installation of every layer of the storage shares to find
what a device contains now. It takes a device and the format the layer expects, such as `ext4`,
`crypto_LUKS`, `LVM2_member` or `gpt`, reads the signatures of the device through
`blkid --probe`, the type of a file system or a container before the type of a partition table,
and ends with the status of `installation_status` of `src/core/storage`: the presence where the
device contains that format, the absence where it contains no signature, or only the entry of its
partition that blkid reports for every partition, and the contradiction,
with a log line that names the format it found, where it contains another one. A device blkid
cannot read is an error. It is a function of the core and the packages of the adapter that calls
it.

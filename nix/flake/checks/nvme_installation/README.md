# The gate of NVMe

An installer in QEMU finds the disk of a target on a controller of NVMe with native sectors of 4096
bytes by the link of eudev that ends in its serial, as a real machine names its disk, and writes a
foreign partition table with a file system and a file onto a neighbour disk the target declares but
never uses. `cymenixos install` must then create the encrypted vault with its LVM and btrfs and the
root on the disk of NVMe and end with 0, `cymenixos install --plan` must end with 0, and the
neighbour disk must keep every byte. The target brings the adapter `nvme_board` of
`system.hardware.model` in its own `src`, as a real machine brings the adapter of its model with the
modules its storage needs early, and must boot alone through OVMF to its login prompt with both
disks attached, its vault opened by the passphrase the gate types, since a key on its plaintext root
would open the vault for whoever reads the disk. Without `nvme` in its initramfs, the target finds
no disk of its root and fails at the unlocking of its vault.

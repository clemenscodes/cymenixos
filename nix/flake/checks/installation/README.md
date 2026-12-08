# Installation

Boots an installer in QEMU, a machine of the platform Linux from the image of `emulation`, with a
second virtual disk beside its own, empty, of 4 GiB and with the serial `cymenixos-target` that the
target machine declares. A program of the installer runs `cymenixos install` of the target machine
with the generation of the target and its closure, which the image of the store of the installer
contains, and reports `probe: installed`. The target machine states the firmware `uefi`, the bootloader `grub_efi`
and a pool `system` with the firmware `uefi`, whose EFI system partition comes first, a partition
`vault` encrypted by a factor `passphrase`, since a key on the plaintext root would open the vault
for whoever reads the disk, with a subpool of LVM whose volume `state` is btrfs with the subvolumes
`home` and `persistent`, a partition `root` of ext4, a swap file and the persistence of a directory
on the subvolume `persistent`, and the adapter `device` of its disks. Its secrets are those of sops,
with the provision of its key of age at `/var/lib/provisioning/age.txt`, which the install
decrypts from the file of age of `machines/secrets` with the identity in place of the card,
so the installer must report `provision_secret: /var/lib/provisioning/age.txt placed`.

The gate then boots the second disk alone through OVMF, without the disk of the installer and
without the store of the host, types the passphrase once the target asks for it, and fails unless
the console of the target shows `cymenixos login:` without an error of its plan, so the target
decrypted its secret `probe` with the key the install placed, the start of the installer within 20 seconds and
its installation within 300 seconds more.

`machines` states the target and the installer, which the gate `storage_plan` shares.

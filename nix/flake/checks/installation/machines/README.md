# Machines

The machines of the gates `installation` and `storage_plan`: the target, a machine of UEFI with
`grub_efi`, whose storage covers every layer the adapter `device` installs, the EFI system
partition its firmware adds among them, and whose pool is `system`, as the pool of the installer
is, since the identifier of every partition follows from the serial of its disk, so the two never
share one; and the installer, the machine of `emulation` without a login, whose program installs
the target where its root partition is absent, and otherwise reads the key of the target from its
root, checks that `cymenixos install --plan` reports nothing to do, gives the first partition of the
disk, the EFI system partition, another identifier and checks that `cymenixos install`
refuses that disk with the status 5 and leaves the identifier as it was. The target decrypts its secret `probe`
with its key of age, which the install provisions from `secrets` with the identity in place of a
card. It also states the blank disk of the target and the first boot of both gates.

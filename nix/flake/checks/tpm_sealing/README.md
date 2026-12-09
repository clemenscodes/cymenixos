# TPM sealing

Boots an installer of UEFI through OVMF in QEMU with a TPM 2.0 of `swtpm` and the firmware OVMF
built with its measurements, which installs a target onto a blank disk: its root a volume of LUKS,
its endpoint `dropbear` with the store `trusted_platform_module`, and its host key in the format of
OpenSSH provisioned from the secrets of the gate `kexec_deployment`. The install seals the host key
in an index of NV of the TPM for the PCRs 4 and 9 that `boot-measurement` of the GRUB of the target
predicts from its boot files and the event log of the firmware.

The target then boots alone through OVMF, and the gate unlocks it over SSH with
`StrictHostKeyChecking=yes` against the public half of that host key, so the initramfs must have
the key from the TPM, and the target must reach its system, where a service appends four zero bytes
to every initramfs of its boot files. Before that, the service empties GRUB on the EFI system
partition, runs `cymenixos boot` with the running generation and expects GRUB back on the partition,
so the boot renews the boot code of the root pool as the install writes it. A third start must report that the TPM releases no host key,
since the measured initramfs differs from the one the key is sealed for, and start no endpoint,
which it reaches only through the GRUB the boot renewed.

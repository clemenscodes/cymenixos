# UEFI

The adapter `uefi` of the port `system.hardware.firmware.platform`: a firmware that starts a
program from the EFI system partition of a disk, as UEFI does, so its interface states the start
`efi_application`. A bootloader for it, such as `grub_efi` or `limine`, places that program on every
EFI system partition its pool states.

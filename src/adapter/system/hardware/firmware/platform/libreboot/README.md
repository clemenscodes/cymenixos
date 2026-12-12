# Libreboot

The adapter `libreboot` of the port `system.hardware.firmware.platform`: the free firmware
Libreboot. Its setting `payload` is the payload in the flash of Libreboot: `grub` by default, which
reads the menu of the bootloader from the disk, so the interface states the start
`grub_configuration`, or `seabios`, which starts the boot sector of the disk as a BIOS does, so
the interface states `boot_sector`, or `unlocker`, a kernel and an initramfs in the flash that the
bootloader `linux_unlocker` builds, which open the encrypted disk and start the system, so the
interface states `kernel_payload`.

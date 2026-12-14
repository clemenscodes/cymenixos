# Libreboot

The adapter `libreboot` of the port `system.hardware.firmware.platform`: the free firmware
Libreboot. Its setting `payload` is what the payload in the flash of Libreboot starts, and the
interface states the same as its start: `menu_file` by default, a payload that reads the menu of
the bootloader from the disk, `boot_sector`, a payload that starts the boot sector of the disk as a
BIOS does, or `kernel_payload`, a kernel and an initramfs in the flash that a bootloader builds,
which open the encrypted disk and start the system. The setting names what the payload starts,
never which bootloader built it, so the firmware knows no adapter of the bootloader.

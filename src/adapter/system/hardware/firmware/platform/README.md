# Platform

The port `system.hardware.firmware.platform`: the firmware the hardware of the machine starts,
such as Libreboot. Its interface states what the firmware `start`s: `boot_sector`, the code in the
first sector of the disk, as a BIOS and SeaBIOS do, `grub_configuration`, the menu of GRUB that a
GRUB in the flash reads, as Libreboot with its payload `grub` does, `efi_application`, a program
on the EFI system partition, as UEFI does, or `kernel_payload`, a kernel with its initramfs that
the firmware starts from its own flash, as Libreboot with its payload `unlocker` does. Replacing its adapter means flashing the firmware and
installing the bootloader anew.

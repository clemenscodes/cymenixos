# Memory stick

Starts the stick of `platform.memory_stick` as a USB stick, without any disk,
until the system in memory writes its status to the console. It starts three times:

- through the GRUB in the image of Libreboot 20240612 for QEMU, whose menu searches a USB stick only
  after the key `s`, the one key this start types;
- through the GRUB of a payload without UEFI that searches every device, without a key;
- through UEFI, without a key.

The stick is behind a controller of EHCI in both starts without UEFI, since the GRUB of Libreboot for
QEMU has no driver for xHCI, and behind one of xHCI under UEFI, whose driver for EHCI reads ten times
slower.

Before these, the payload without UEFI starts from a stick whose reads stall for longer than the 5 seconds the BIOS
of QEMU waits. GRUB then cannot read the initramfs, and the menu has to state that and start no kernel.

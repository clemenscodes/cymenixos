# Memory stick

Builds the stick of `platform.memory_stick` from the image of a system in memory whose login is on
the serial console, boots it in QEMU through OVMF from a USB stick behind xHCI, and fails unless
the console shows the status of the system in memory, that it waits for `cymenixos deploy` over
SSH as root, within 120 seconds.

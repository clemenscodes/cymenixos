# MBR boot

Boots a machine in QEMU whose pool is a master boot record with five partitions, so the first
three are primary, the fourth slot is the extended partition, and the fourth partition and the root
are logical ones, with sizes in MiB and shares of the rest. The firmware `bios` of the pool adds no
partition on MBR: `grub_bios` writes its core into the gap before the first partition, the BIOS of
QEMU starts the boot sector, GRUB reads its menu from the root on the logical partition 6, and the
initramfs finds that root by the signature of the disk and its number. The gate fails unless the
console shows the login prompt within 20 seconds from the start of QEMU.

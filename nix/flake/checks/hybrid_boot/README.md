# Hybrid boot

Boots one disk of a machine in QEMU twice, whose pool has the firmware `hybrid` and whose
bootloader is `limine`: the pool adds the BIOS boot partition and the EFI system partition, the
boot files and `limine.conf` live on a partition of vfat at `/boot`, which limine reads, and the
adapter `image` of its disks writes limine into the BIOS boot partition, onto the EFI system
partition and below `/boot`. The first boot starts the disk through the BIOS of QEMU, the second
through OVMF. The gate fails unless the console shows the login prompt within 20 seconds from the
start of QEMU in each boot.

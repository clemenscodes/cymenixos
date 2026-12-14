# Boot sector

The part `boot_sector` of the installation of the family `grub`: the program `grub-bios-installation`, which
writes the boot code of GRUB for the BIOS onto a disk, as `grub-bios-setup` does, without guessing
any device. It takes the disk, the first sector of its BIOS boot partition or of the gap of a disk
of MBR and the sectors of that partition. It writes the core image into the partition, refusing a core image
larger than it, sets the first block of the list in the first sector of the core image to the
second sector of the core image, writes the first 440 bytes of `boot.img` into the first sector of
the disk, so the table of the partitions stays, sets the sector of the core image in it, and
replaces the check of the drive with two operations that do nothing, as GRUB does for a hard disk.

# Bootloader

The port `system.startup.bootloader`: the program the firmware starts, which offers every flavor
of every generation and starts the default flavor of the newest one where nobody chooses. Its
settings are `menu.timeout`, the time the menu waits, and `files`, the `directory` of the boot
files and the `mount_point` of the volume that contains them. It receives the early files of the
start, and its interface states the `menu`, its `path`, its `header` and the `entry_template` of
an entry, which the transition fills for every flavor, the boot `files` with their
`directory` and `mount_point`, the `formats` of the file systems it reads its boot files from, and
its `installation`. `installation.disk` is the program that writes the code of the bootloader for
the BIOS onto a disk, or none where the firmware starts the bootloader otherwise, as Libreboot
starts its payload. The image of a disk and the installation onto a real disk run it with the disk,
the first sector and the sectors of its BIOS boot partition and the number of that partition, or
with the gap before the first partition of a disk of MBR and no number. `installation.efi_system`
is the tree that belongs on every EFI system partition of the pool of the root, such as
`EFI/BOOT/BOOTX64.EFI`, and `installation.boot_tree` the tree that belongs below the mount point of
the boot files, each none where the bootloader needs none.
`installation.optical_disc` is the image of the code of the bootloader that the firmware loads
from an optical disc through El Torito without emulation, or none where the bootloader starts from
no optical disc. The optical image places it on the disc and names it as the image the firmware
loads.
Where it received early files, its interface states the `early_archive`: its `path` on the machine
and its `writer`, the program that writes their archive below the directory it receives, so the
writer of a disk places the archive the first start reads, as the transition writes it at every
later start.

# Bootloader

The port `system.startup.bootloader`: the program the firmware starts, which offers every flavor
of every generation and starts the default flavor of the newest one where nobody chooses. Its
settings are `menu.timeout`, the time the menu waits, and `files`, the `directory` of the boot
files and the `mount_point` of the volume that contains them. It receives the early files of the
start, and its interface states the `menu`, its `path`, its `header` and the `entry_template` of
an entry, which the transition fills for every flavor, the boot `files` with their
`directory` and `mount_point`, and its `installation`, the program that writes the code of the
bootloader onto a disk, or none where the firmware starts the bootloader itself, as Libreboot
starts its payload. The disk image runs the installation with the disk, the first sector of its
partition of the purpose `boot_code` and the sectors of that partition.

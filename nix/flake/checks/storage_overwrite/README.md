# The gate of the overwrite

An installer in QEMU writes a foreign partition table with a file system and a file onto the disk
of a target, which states a table of its own. `cymenixos install --plan` must end with 5, and
`cymenixos install` without a terminal, and with `--overwrite` for another serial, must end with 5
and keep the file. `cymenixos install --overwrite` with the serial of the disk must then end with
0, `cymenixos install --plan` with 0, and the target must boot alone to its login prompt.

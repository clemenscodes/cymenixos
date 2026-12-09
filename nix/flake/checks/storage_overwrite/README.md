# The gate of the overwrite

An installer in QEMU writes a foreign partition table with a file system and a file onto the disk
of a target, which states a table of its own. `cymenixos install --plan` must end with 5, and
`cymenixos install` without a terminal, and with `--overwrite` for another serial, must end with 5
and keep the file. `cymenixos install --overwrite` with the serial of the disk must then end with
0, `cymenixos install --plan` with 0. The target encrypts its partition `vault` with a passphrase,
and an install with another passphrase must end with 5 without consent, since no key it names opens
that volume, and with 0 with the consent, which encrypts the volume anew. The target must then boot
alone to its login prompt with the second passphrase.

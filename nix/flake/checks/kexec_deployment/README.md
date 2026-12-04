# The gate of the deployment over SSH

A running system in QEMU with a blank disk beside its own admits root over SSH with the key of
`foreign_code`, through the remote shell `dropbear` and a lease of `udhcpc`, and QEMU forwards a
port of the gate to its port 22. Once its login prompt appears and its SSH answers, the gate runs `cymenixos deploy`
on its own side with that key: it sends the image of a system in memory, a machine whose pool is
`memory` and whose disks are `memory_image`, kexecs into it, sends the closure of the target and
installs the target onto the blank disk with the consent to overwrite it and a passphrase, and
restarts. The target starts from that disk through BIOS, its root a volume of LUKS with the
endpoint `dropbear` and the adapter `wired_board` of `system.hardware.model`; once it asks for the
passphrase, the gate hands it over SSH into the initramfs, and the target must reach its login
prompt.

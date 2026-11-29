# Transition

Boots a machine of the platform Linux in QEMU whose program service switches it with
`cymenixos switch` to a second generation, whose own program service reports, leaves a marker and
rolls the machine back with `cymenixos roll-back`; the first generation then reports the rollback.
It fails unless the serial console shows the switch to generation 2 and the rollback to
generation 1 within 240 seconds.

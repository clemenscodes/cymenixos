# Arguments

The arguments of QEMU of the deploy rehearsal: `network`, the socket of multicast on the loopback
of the build in `network_group` with the model of the network card and the hardware address of a
machine, `card`, an emulated card
of canokey with its store, `variable_firmware`, OVMF with its variables in a file and a reset that
restarts the machine in place, `module`, the TPM behind the socket of `swtpm`, `console`, the
serial console on a socket with its log, and `board`, the board, its processor and its memory.

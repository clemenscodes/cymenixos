# The gate of the unlock from afar

An installer in QEMU installs a target of UEFI whose root partition is a volume of LUKS opened by a
passphrase, with the endpoint `dropbear` of the unlocking and the key of `foreign_code` among its
authorized keys, and the adapter `wired_board` of `system.hardware.model` for its network card.
QEMU forwards a port of the gate to the port 22 of the machine. On the first start of the target,
nobody types on its console: once it asks for the passphrase, the gate logs in to its initramfs
over SSH and hands the passphrase to `unlock`, and the target must reach its login prompt. On the
second start, the gate hands a wrong passphrase three times, the unlock fails, and the gate must
reach the shell of rescue over SSH, which writes to the console of the machine.

# The cases of the start of the system in memory

Every case reads the text of the program `memory-start`, with and without a signer of the
bootloader, and checks that it starts the system in memory through a one-shot entry of the firmware
and the init, through kexec without EFI variables, and that it signs the kernel under Secure Boot.

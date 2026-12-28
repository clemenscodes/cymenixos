# transition_infrastructure_program_runner_child_process

The adapter of the port `program_runner` that starts a program of a generation, such as `boot`,
`switch` or `signature`, with the arguments a use case hands it after its path, waits until it
ends, and reports every status but success as an error. It receives the root of the machine: a
program of the running machine starts as it is, and a program of a machine below a directory, such
as the root an installation mounts at `/mnt`, starts through `chroot` inside that directory, so
every path the program names, such as the boot directory, is a path of that machine.

It also reads the standard output of a program it starts the same way, such as a secret that a
program of decryption of an adapter of the secrets prints, which so never reaches a file. It hands
such a program the standard input and the standard error of the command, so a card asks for its PIN
at the terminal of the owner.

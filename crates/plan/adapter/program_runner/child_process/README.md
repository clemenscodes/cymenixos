# plan_adapter_program_runner_child_process

The adapter of the port `program_runner` that starts a program as a child process with its
arguments and its environment, waits until it ends, and reports its success or its status.

Where the plan runs as the first process of the machine, at its start in the initramfs and in its
first stage, and `/dev/kmsg` exists, the adapter relays the standard output and the standard error
of every program: each byte reaches the console at once, so a prompt without a line end shows, and
each line also reaches the log of the kernel as `cymenixos: <program>: <line>`, so `dmesg` keeps
what the start printed. Every other plan, such as the `run` of a service, leaves the output of its
programs as it is.

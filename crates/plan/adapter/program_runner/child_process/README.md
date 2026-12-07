# plan_adapter_program_runner_child_process

The adapter of the port `program_runner` that starts a program as a child process with its
arguments and its environment, waits until it ends, and reports its success or its status.

Where the plan runs as the first process of the machine, at its start in the initramfs and in its
first stage, and `/dev/kmsg` exists, every program writes its standard output and its standard
error to the log of the kernel itself, which shows every line on the console as well, so `dmesg`
keeps what the start printed. The plan opens no pipe and relays nothing: a daemon that a program leaves
behind keeps that file as long as it runs, and nothing waits for it. A program that asks the person,
such as the unlocking of the storage, reads and writes `/dev/console` itself and stays a terminal.
Every other plan, such as the `run` of a service, leaves the output of its programs as it is.

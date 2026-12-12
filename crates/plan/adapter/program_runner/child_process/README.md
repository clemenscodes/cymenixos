# plan_adapter_program_runner_child_process

The adapter of the port `program_runner` that starts a program as a child process with its
arguments and its environment, waits until it ends, and reports its success or its status.

Where the plan runs as the first process of the machine, at its start in the initramfs and in its
first stage, and `/dev/kmsg` exists, every program writes its standard output and its standard
error into a pipe, and a relay reads it: the request `cymenixos kernel-log` with the name of the
program, which the plan starts as a process of its own for every program. The relay writes every
line as one record into the log of the kernel, at the level info and under the name of the program,
unless the line begins with a name of its own and a colon, as `cymenixos:` behind `setpriv`
does, so `dmesg` keeps what the start printed, a line never breaks into pieces, and a line that only
informs never appears as a warning; it splits a line longer than one record of the kernel takes into
several records. The plan waits for the relay at most 200 milliseconds after its program ends: a
daemon that a program leaves behind keeps the pipe as long as it runs, its relay keeps reading, and
the plan collects that relay once it ends, at the next program. A relay that fails never changes
the outcome of its program: the plan writes its error into the log of the kernel at the level
error, and where the relay cannot start, it runs the program with the output it inherits. A
program that asks the person, such as the unlocking of the storage, reads and writes
`/dev/console` itself and stays a terminal. Every other plan, such as the `run` of a service,
leaves the output of its programs as it is.

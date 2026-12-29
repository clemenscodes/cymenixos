# Invocation program

Writes a list of invocations of the concept `process` as a program of the shell, the one form in
which the platform Linux runs the work of a phase: the activation, the switch, the boot and the
signature of a flavor, the program `/init` of the initramfs, the stages of the init and the run
of its services, and the activation of a home. `text` yields the text of the program and
`executable` the path of the program itself, so the kernel, a service manager or another program
starts it directly.

It receives the `name` of the program, its `invocations`, its `handoff`, none by default or the
invocation that replaces the program once every invocation has succeeded, and its `rescue`, none
by default or the invocation that replaces it when an invocation fails. The program runs the
invocations in the order of the list with `errexit` and `nounset`, repeats an invocation that
states a `retry` at its interval until it succeeds or its time bound passes, hands every variable
of the `environment` of an invocation to its program alone, and reads an argument that is a
parameter of the kernel from `/proc/cmdline` right before the invocation that needs it, so an
invocation before it may mount the file system of the processes, the last value where
the command line states it twice. An invocation that fails ends the program with its status after
the line `error: <name>: <program and arguments> ended with status <status>` on its error output,
or hands over to the rescue where it has one, and so does a handoff that cannot start and a
parameter of the kernel that the command line lacks.

An invocation whose `necessity` is `none` never ends the program: its error is printed with the
words that the machine goes on without it, and recorded in `/dev/step_omissions`, the
`omission_file`, since `/dev` alone outlives the initramfs. A program without
a handoff, such as the switch, runs all its other invocations and then ends with the status 1, so
its caller sees the error.

The time of a step and the bound of a retry are measured with `/proc/uptime`, since the clock can
jump by years while a machine starts. In front of the mount of `/proc` the time counts as 0, so an
invocation with a retry comes after that mount.

Every argument and every description of an invocation is a literal that `escapeShellArg` quotes,
so a `$` in it is text the program passes on unchanged and never an expansion. The check SC2016
of shellcheck, which assumes the opposite of a single quote, is therefore off for these programs.

# transition_adapter_plan_runner_child_process

The adapter of the port `plan_runner` that starts a plan as a program, since a plan is an
executable, with the arguments a use case hands it after its path, waits until it ends, and reports
every status but success as an error. It receives the root of the machine: a plan of the running machine starts as it is, and a plan of a machine below a
directory, such as the root an installation mounts at `/mnt`, starts through `chroot` inside that
directory, so every path the plan names, such as the boot directory, is a path of that machine.

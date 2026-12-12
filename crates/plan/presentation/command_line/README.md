# plan_presentation_command_line

The request `cymenixos plan` of the command line `cymenixos`. It receives the path of a plan, composes the adapters of the family
`plan`, follows the plan through the conductor, and ends with the status 0 once a plan without a
handoff is complete; every error reaches the standard error with its reason, and so does every
error of a plan with a rescue, such as a failed step or a failed handoff, before the rescue replaces
the process.

It provides the request `cymenixos kernel-log <program>` as well, the relay of the adapter
`child_process` of the port `program_runner`: it writes every line of its standard input into the
log of the kernel as one record, at the level info and under the name of the program.

# Process

What a machine starts: an `invocation` of a program with its `arguments`, each a text or a
parameter of the kernel, and its `environment`; a `step`, an invocation with the steps it follows
and its `retry`, the `interval` at which a step that fails runs again and the `time_bound` after
which it fails for good, each a `duration` in `milliseconds`; and a `plan` of steps with the
`handoff` that replaces the process once every step has succeeded and the `rescue` that replaces
it when a step fails. The executor of plans follows a plan, and every adapter that works early,
starts the system or activates a generation contributes its steps.

`structures` is the structure of each of them. `argument.text` and `argument.kernel_parameter`
yield an argument, `invocation` yields the invocation of a program with texts as its arguments,
`step` yields a step from its name, its invocation and its declaration, such as its
`predecessors`, `program_step` yields the step that invokes a program with texts as its
arguments after the steps it names, and `marker_step` yields a step that marks a point of a plan
after the steps it names, through a program that does nothing, such as `true`.

`seconds_text` and `minutes_text` write a duration as exact decimal text in seconds or in minutes,
such as `0.1` for 100 milliseconds and `3600` for an hour, never the text of a float like
`0.100000`, for every program whose configuration takes a number of seconds or minutes.

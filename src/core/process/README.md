# Process

What a machine starts: an `invocation` of a program with its `arguments`, each a text or a
parameter of the kernel, its `environment`, and its `retry`, none by default or the `interval` at
which an invocation that fails runs again and the `time_bound` after which it fails for good, each
a `duration` in `milliseconds`. Its `necessity` is `root` by default, so a program ends where the
invocation fails for good, or `none` for an invocation the machine can go without, such as a
setting of its hardware: its error is printed and recorded, and the program goes on. Every adapter that works early, starts the system or activates a
generation offers its invocations in the phases of its channel, a list each, and the program of
each phase runs them in the order of its list.

`structures` is the structure of each of them. `argument.text` and `argument.kernel_parameter`
yield an argument, and `invocation` yields the invocation of a program with texts as its
arguments.

`seconds_text` and `minutes_text` write a duration as exact decimal text in seconds or in minutes,
such as `0.1` for 100 milliseconds and `3600` for an hour, never the text of a float like
`0.100000`, for every program whose configuration takes a number of seconds or minutes.

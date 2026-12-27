# Progress bound

The bound of a wait for a machine of QEMU, as functions a gate reads with `source`. A bound ends a
deadlock and never measures the speed of the host, so past its time a machine that still works
goes on.

`bound_start <process> <milliseconds>` starts the bound of the process of QEMU, and `bound_passed`
succeeds once the bound ends the wait, with its cause in `bound_reason`. Before its time it never
does. After it, two measures of the processor time of QEMU decide:

- `idle`: QEMU used less than 1 second of processor time since the start or the last look, 20
  seconds apart, as a machine that sleeps. An idle guest with four processors uses about 0.3
  seconds in that time, and a boot that works uses more even on a host with a high load.
- `processor time of the limit used`: QEMU used the processor time its four processors have in the
  time of the bound, as a machine that loops. A boot of a gate reports within a fraction of it.

A machine that sleeps before the time of its bound ends at most 20 seconds after it, since the
first look counts the processor time from the start.

The build of the functions runs `test.sh` with a process that sleeps, one that loops and one that
works slowly past its time, so no gate reads functions that miss one of the three.

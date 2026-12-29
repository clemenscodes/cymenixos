# Battery charge

Runs the program `battery-charge` of the adapter `thinkpad` against directories with the files of
the kernel that describe the slots and the batteries of a ThinkPad, and refuses one whose exit code
or whose thresholds differ from its cases. A machine whose slots are empty succeeds, so it starts on
its power supply alone. A battery that is in its slot, but that the kernel has not registered yet or
that has no thresholds yet, fails, so the invocation retries. Every registered battery receives the
charge.

The files are ordinary files, so the check does not show what the
embedded controller makes of the thresholds.

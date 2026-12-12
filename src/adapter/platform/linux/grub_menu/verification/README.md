# Verification

The part `verification` of the menu of GRUB of the platform, for a menu whose starts a measured
program seals something for, such as the host key of the endpoint `dropbear`. It yields two
programs.

`boot-verification` runs at every start of the machine, once the boot files are mounted. It asks
`boot-measurement start` for the prediction of the start that runs now, a start of the firmware or
a start of GRUB, reads the PCRs 4 and 9 of SHA-256 from the TPM, and compares them. It prints
`boot-verification: this <kind> start matches its prediction`, or a line `error:` with both
predicted and both found values where they differ, and it never fails the start. It writes the
result beside the menu, into `verification-firmware` or `verification-grub`, as the path of the
measurement and `match` or `mismatch`, and writes the file only where its line changes. A machine
without a TPM, and a start that the measurement predicts no line for, such as an installer, record
nothing.

`boot-verification-check` runs in the plan `signature` after every measured program, so at every
boot, switch and installation. It reads the kind of the next default start from the entry
`default` of the menu, a start of the firmware where that entry runs `bootnext`, verifies the start
that runs now, and then reads the record of that kind. Where the same measurement failed for a
start of that kind on this machine, the next default start would release nothing sealed, so it
prints a line `error:` and fails, and the transition does not complete. Where it matched, it says
so, and where no start of that kind ran with this measurement yet, such as after an installation
or after a change of the measurement, it states that the prediction is unverified on this machine
and lets the transition complete, since a start of the firmware that the TPM releases no host key
for restarts once through GRUB, as the README of the endpoint `dropbear` states.

The step at the start only reports: where no prediction can be made, such as without an event log
of the firmware, or the TPM gives no registers, it says so and the start goes on, since a report
must never end a start in the rescue.

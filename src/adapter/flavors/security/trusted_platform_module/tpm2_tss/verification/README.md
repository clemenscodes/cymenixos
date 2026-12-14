# Verification

The part `verification` of the adapter `tpm2_tss`, `measurement-verification`, the
`verification` of the sealing of the port, which a consumer hands the bootloader. It receives the
program of the starts of the bootloader and a mode, and does nothing on a machine without a TPM.

With `start`, at every start of the machine once the boot files are mounted, it asks the part
`prediction` for the prediction of the start that runs now, reads the PCRs 4 and 9 of SHA-256 from
the TPM and compares them. It prints
`measurement-verification: <kind> start matches its prediction`, or a line `error:` with both
predicted and both found values where they differ, and it never fails the start.
It writes the result into the directory the bootloader names for it, beside its menu,
into `verification-firmware` or `verification-grub`, as the paths of the prediction and of the
starts and `match` or `mismatch`, and writes the file only where its line changes. A start that the
bootloader predicts no line for, such as an installer, records nothing, and where no prediction can
be made, such as without an event log of the firmware, or the TPM gives no registers, it says so
and the start goes on, since a report must never end a start in the rescue.

With `check`, in the phase `signature` after every sealing, so at every boot, switch and
installation, it reads the kind of the next default start from the bootloader, verifies the start
that runs now, and then reads the record of that kind. Where the same prediction failed for a start
of that kind on this machine, the next default start would release nothing sealed, so it prints a
line `error:` and fails, and the transition does not complete. Where it matched, it says so, and
where no start of that kind ran with this prediction yet, such as after an installation or after a
change of the prediction, it says that the prediction is unverified and lets the transition
complete, since a start of the firmware that the TPM releases nothing for restarts once through
GRUB.

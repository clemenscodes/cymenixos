# Prediction

The part `prediction` of the adapter `tpm2_tss`, `measurement-prediction`: the program that predicts
the PCR 4 and the PCR 9 of SHA-256 of every start the bootloader states. It receives the program of
the starts of the bootloader as its argument, which prints a line per start, as the README of
`src/core/startup` states, and prints for each, in that order, PCR 4, PCR 9 and the kernel. PCR 4
replays the events of the firmware before its first application from the event log of the current
start, which it reads from securityfs, mounting it where it is absent, or else from
`/run/cymenixos/deployment/firmware_measurements`, the log a deployment read on the running machine
before its kexec, since a start through kexec may lose the log of the firmware. After the first
separator of PCR 4 it leaves out every action of the firmware, the `Returning from EFI Application
from Boot Option` and the `Calling EFI Application from Boot Option` again that a boot option adds
when it fails before the one that starts, so the prediction is that of a start whose first option
starts, as a start through `BootNext` always is. It then extends the Authenticode hash, from
`pesign`, of every program of EFI the start loads, such as GRUB and the kernel, or the kernel alone
for a start of the firmware. PCR 9 extends the SHA-256 of the command line of the start in UTF-16LE,
with its terminating zero where the start states `zero`, as the stub of the kernel measures what
GRUB hands it, and the SHA-256 of the initramfs. Without an event log it fails.

With the second argument `start` it prints one line alone, the prediction of the start that runs
now, which the bootloader names: its kind followed by its PCR 4, its PCR 9 and its kernel, or by
`unpredicted`. The part `verification` compares that line with the PCRs of the start.

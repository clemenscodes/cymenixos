# Unsealing

The part `unsealing` of the adapter `tpm2_tss`, `measurement-unsealing`, the `program` of the
unsealing of the port, a script of the shell of busybox that runs in the initramfs and writes its
messages to the console. It receives the first index of NV and the path of the target.

It computes the policy of the current PCRs 4 and 9 in a trial session, compares it with the
authorization policy `tpm2 nvreadpublic` states for every index, and reads only an index whose
policy matches, with its size and a policy session of the same PCRs, so no read fails and no error
of the TPM reaches the console. Once it has read the secret, it locks that index against every
further read with `tpm2 nvreadlock` until the TPM starts anew, since the PCRs 4 and 9 retain their
values while the system runs, and the running system could read the secret with the same policy.

It succeeds where it wrote the target. It fails without a TPM and where no index releases the
secret for a start of the bootloader, whose command line names `BOOT_IMAGE`. Where no index
releases it for a start the firmware made itself, it loads efivarfs, mounts it, writes the number
of `BootCurrent` into the variable `CymenixOSBootNext` of `platform.firmware_attempt` and restarts
the machine at once, so the bootloader starts the same generation itself, whose own index releases
the secret. A start of the bootloader never restarts, so the machine restarts once at most.

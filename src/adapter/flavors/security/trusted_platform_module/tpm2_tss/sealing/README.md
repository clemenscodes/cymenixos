# Sealing

The part `sealing` of the adapter `tpm2_tss`, `measurement-sealing`, the `program` of the sealing
of the port. It receives the program of the starts of the bootloader, the file of the secret and
the first index of NV, and does nothing on a machine without a TPM. A missing secret is an error,
so an installation never ends with a secret that nothing sealed.

It asks the part `prediction` for the PCRs 4 and 9 of every start, removes every index of NV from
the first index to the eighth after it, and defines one index per predicted start, for the first
eight, with the attributes `ownerwrite|policyread|read_stclear` and the policy of the PCRs 4 and 9
predicted for that start, and writes the secret there. No index admits a read through the
hierarchy of the owner, so only a start that the firmware, the bootloader, the kernel, its command
line and its initramfs measured as predicted reads it. Its work lives in a directory below `/run`
that it removes again.

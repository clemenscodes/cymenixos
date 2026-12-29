# Driver digests

`driver-digests <log>` prints the SHA-256 of every program of EFI that the firmware measured into PCR 2, one line
each, from the event log of the TPM, `/sys/kernel/security/tpm0/binary_bios_measurements`. These are the drivers in
the option ROMs, such as the one of a graphics card, with the digest that `db` needs for them. It ends with an
error where the log has no digests of SHA-256 or ends inside an event.

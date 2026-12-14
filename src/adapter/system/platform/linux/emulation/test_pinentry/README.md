# Test pinentry

The pinentry of a gate: a function of a passphrase that yields a program speaking the protocol of
pinentry, Assuan, which answers every `GETPIN` with that passphrase and every other command with
`OK`. A probe that runs `cymenixos enroll` in a machine without an agent of GnuPG names it in
`PINENTRY_PROGRAM`, so the passphrase of the enrollment reaches `cymenixos` through the same
protocol as the pinentry of the owner, without a terminal.

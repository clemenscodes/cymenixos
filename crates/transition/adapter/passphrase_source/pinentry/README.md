# Pinentry

The adapter `pinentry` of the port `PassphraseSource` of the family `transition`: it starts the
program that `PINENTRY_PROGRAM` names, such as `card-pinentry` of the platform, which the command
`cymenixos` sets, speaks the protocol of pinentry with it, sends the prompt as `SETDESC` and asks
`GETPIN`, and takes the line of data of the answer, whose escapes of percent it decodes. So a
passphrase, such as the one `cymenixos unlock` sends to another machine, comes from the pinentry of
the machine the person works at and never from a terminal. A new passphrase is asked twice and
refused where the answers differ.

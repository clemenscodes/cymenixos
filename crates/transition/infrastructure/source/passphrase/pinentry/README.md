# Pinentry

The adapter `pinentry` of the port `PassphraseSource` of the family `transition`: it starts the
program that `PINENTRY_PROGRAM` names, such as `card-pinentry` of the platform, which the command
`cymenixos` sets, speaks the protocol of pinentry with it, sends the prompt as `SETDESC` and asks
`GETPIN`, and takes the line of data of the answer, whose escapes of percent it decodes. So a
passphrase, such as the one `cymenixos unlock` sends to another machine, comes from the pinentry of
the machine the account works at and never from a terminal. The request for a
repetition takes the next step of the heading of its window.

It retains the identifier of every pinentry it runs while that runs, and `stop_requests` sends each
`SIGTERM`, so a request that lost a race, such as the reading of the FIDO2 PIN of a card here while
the card of another machine answered, ends its pinentry, which `card-pinentry` turns into the end of
the prompt on every machine it asked.

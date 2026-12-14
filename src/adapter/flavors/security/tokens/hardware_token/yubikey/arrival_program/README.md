# Arrival program

The program `token-arrival`, the service `token_arrival` of every account at a seat, which the
adapter `yubikey` builds from the `arrival.programs` offered in the channel `tokens`:
`shared_programs`, the programs of offers that name no user, which run for every account, and
`account_programs`, each an `account` and its `programs`, which run only for that account. The
script `token_arrival.sh` reads every two seconds the interfaces of USB of the class of smart cards, `0b`, below
`/sys/bus/usb/devices`, and runs every arrival program of its account whenever that set changes and
is not empty, until every program succeeds or five times, so a token plugged in reaches every
program once and no token is addressed while nothing changes. An account without an arrival
program waits without watching.

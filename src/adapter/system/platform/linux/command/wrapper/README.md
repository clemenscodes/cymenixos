# Command wrapper

`command_assembly` of the platform: the program of the family `transition`, wrapped by
`makeBinaryWrapper` in `wrapper_package` beside it with the `programs` and the `variables` a caller hands it, beside what every
command needs: `ssh` and `tar`, which reach the machine a request deploys or unlocks, and `nix`,
which reads the closure of a generation, even where `cymenixos hierarchy` runs inside the root of an
installation that knows no other program, at the end of `PATH`. The `PATH` of the account comes first, so the `ssh` of the account with its configuration
wins. It names no pinentry: `PINENTRY_PROGRAM`, through which a request asks for a passphrase or
the PIN of a card, is one of the `variables`, which an adapter of an agent of keys offers, so a
command without such an adapter asks nobody and a request that needs a PIN ends with the error
that `PINENTRY_PROGRAM` names none.

`command_composition` of the platform hands it the `programs` and the `variables` that the adapters
of a machine offer as `command` in the channel `root`, so a command contains the programs of the
cards only where its machine chooses an adapter of cards: an adapter of hardware tokens hands it
its module of PKCS#11 in `PKCS11_MODULE` and the module of a card forwarded from another machine,
`p11-kit-client.so`, in `PKCS11_CLIENT_MODULE`, the factor `fido2` of the unlocking the programs of
`libfido2`, an adapter of the privilege elevation its program in `ELEVATION_PROGRAM`, and an
adapter of an agent of keys its pinentry in `PINENTRY_PROGRAM`. The
generation contains the command without any of them, for the transition, which runs as root. The
plans, the activation and the initramfs run the program itself.

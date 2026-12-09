# Command wrapper

The `cymenixos` a person runs, `packages.cymenixos_command`: the program of the family
`transition`, wrapped by `makeBinaryWrapper`, whose `PATH` ends with the programs its requests run
on the client, `age`, which encrypts, and `rage` and `age-plugin-yubikey`, which decrypt a secret
with the card of the person and ask for its PIN through `card-pinentry` of the platform, which
`PINENTRY_PROGRAM` names, so the pinentry appears on the screen of every machine whose agent of
GnuPG the person reaches and never on a terminal,
the programs of `libfido2`, which enroll a card and read its hmac-secret, and `ssh` and `tar`, which
reach the machine a request deploys or unlocks. The `PATH` of the person comes first, so the `ssh`
of the person with its configuration wins. The hierarchy places this command, and the flake offers
it as `packages.<system>.cymenixos`, so a person types `cymenixos deploy` on any machine. The plans,
the activation and the initramfs run the program itself, so no image of a machine contains these
programs.

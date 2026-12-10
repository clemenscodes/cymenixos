# Command wrapper

The `cymenixos` a person runs, `packages.cymenixos_command`: the program of the family
`transition`, wrapped by `makeBinaryWrapper`, whose `PATH` ends with the programs its requests run
on the client, `age` and `age-plugin-yubikey`, which encrypt a secret for the cards of the person,
`card-pinentry` of the platform in `PINENTRY_PROGRAM`, through which a request asks for the PIN of a
card on the screen of the machine whose agent of GnuPG the person reaches and never on a terminal,
the module of PKCS#11 of the card plugged in here, `libykcs11` of yubico-piv-tool, in
`PKCS11_MODULE`, and the module of a card forwarded from another machine, `p11-kit-client.so`, in
`PKCS11_CLIENT_MODULE`, through which a request decrypts a secret with whichever card answers,
the programs of `libfido2`, which enroll a card and read its hmac-secret, and `ssh` and `tar`, which
reach the machine a request deploys or unlocks. The `PATH` of the person comes first, so the `ssh`
of the person with its configuration wins. The hierarchy places this command, and the flake offers
it as `packages.<system>.cymenixos`, so a person types `cymenixos deploy` on any machine. The plans,
the activation and the initramfs run the program itself, so no image of a machine contains these
programs.

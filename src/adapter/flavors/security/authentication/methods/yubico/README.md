# Yubico

The adapter `yubico` of the port `flavors.(flavor).security.authentication.methods.(method)`:
a YubiKey that proves the identity of an account, a factor of the kind `yubico_otp` of every
service the `services` of the port name, or of every service, if they name none, with
`pam_yubico` of its package as its module. Its `mode` is
`client` by default, as for `pam_yubico` itself, or `challenge_response`. In the mode
`challenge_response` the key responds to a challenge against the files below `~/.yubico` of the
account, and the adapter names no client. In the mode `client` a server of verification checks a
password of a key that is valid for a single login, and the adapter requires its `client`: the
`identifier` of the client of the service of Yubico, its `registrations`, each an `account` and
the `identifiers` of its keys, the first twelve characters of a password of the key, which become
the real file `/etc/yubikey_mappings`, and its `servers`, the addresses that verify a password,
those of Yubico where it names none. A client without its `client`, or a challenge response with
one, is an error at `client`.

The `position` of the port orders it among the other factors. `yubico-pam` is a program of the
generation, so `ykpamcfg` is at hand to write the challenge of a key into `~/.yubico`.

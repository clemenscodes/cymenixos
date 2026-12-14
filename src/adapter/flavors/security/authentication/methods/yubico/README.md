# Yubico

The adapter `yubico` of the port `flavors.(flavor).security.authentication.methods.(method)`:
a YubiKey that proves the identity of an account, a factor of every service whose purpose the
`purposes` of the port name, or of every service, if they name none. The factor offers one module,
for the interface `pam`: `pam_yubico` of its package, with the arguments the adapter renders from
its own settings, so a stack of another interface refuses it. Its `mode` is `client` by default, as
for `pam_yubico` itself, or `challenge_response`, which the module receives as
`mode=challenge-response`. In the mode `challenge_response` the key responds to a challenge against
the files below `~/.yubico` of the account, and the adapter names no client. In the mode `client` a
server of verification checks a password of a key that is valid for a single login, and the
adapter requires its `client`: the `identifier` of the client of the service of Yubico, which the
module receives as `id`, its `registrations`, each an `account` and the `identifiers` of its keys,
the first twelve characters of a password of the key, which become the real file
`/etc/yubikey_mappings`, the `authfile` of the module, and its `servers`, the addresses that verify
a password, the `urllist` of the module, those of Yubico where it names none. A client without its
`client`, or a challenge response with one, is an error at `client`.

`yubico-pam` is a program of the generation, so `ykpamcfg` is at hand to write the challenge of a
key into `~/.yubico`. The adapter offers its factor in the channel `authentication` and its program
and files in the channel `root` of the interface `linux`.

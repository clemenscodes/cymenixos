# Yubico

The adapter `yubico` of the port `flavors.(flavor).security.authentication.methods.(method)`:
a YubiKey that proves the identity of an account, a factor of the kind `yubico_otp` of every
service the `services` of the port name, or of every service, if they name none. Its settings are
the settings of that kind, which it hands to the stack as they are: in the `mode`
`challenge_response` the key responds to a challenge against the files below `~/.yubico` of the
account; in the mode `client` the service of Yubico checks a password of the keys of
`identifiers` that is valid for a single login. The `position` of the port orders it among the
other factors. `yubico-pam` is a program of the generation, so `ykpamcfg` is at hand to write the
challenge of a key into `~/.yubico`.

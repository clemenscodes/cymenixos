# GnuPG

Every request for a PIN appears on this machine and on every machine whose agent is forwarded below
`/run/user/<id>/gnupg-remote`, and the first answer wins. The module of Home Manager does the same. The
PIN never enters the keyring of the desktop, so pinentry does not offer to save it.

`gnupgdir.nix` computes the directory of the sockets like `common/homedir.c` of GnuPG, with z-base-32.

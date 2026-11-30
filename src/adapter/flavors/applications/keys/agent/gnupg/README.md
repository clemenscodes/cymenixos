# GnuPG

The adapter `gnupg` of the port `flavors.(flavor).applications.keys.agent`: GnuPG among the
programs of the user, its agent as a service of the user, `gpg-agent` in the foreground, and its
directory `.gnupg`, which the user alone reads and the machine keeps across starts.
`.gnupg/gpg-agent.conf`, from `foreign_code/gpg-agent.conf`, names the program of the setting
`passphrase.prompt`, `pinentry-curses` by default, which requests the passphrase of a key, and
`.gnupg/scdaemon.conf` states the options of the setting `smart_card.options`, `disable-ccid` and
`pcsc-shared` by default, so the daemon of the smart cards reaches a card through pcscd and shares
it with other programs. Every interactive zsh of the user runs `foreign_code/initialization.zsh`,
which sets `GPG_TTY` to its terminal, where the prompt requests the passphrase.

For every trusted key of the node, the activation of the home imports the public key from its
file, then gives every such key ultimate trust and checks the trust database, so a signature by
that key never warns that the key is not certified. Its interface offers `gpg2` of its package as
the program that signs.

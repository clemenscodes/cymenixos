# Signature

The part `signature` of the menu of GRUB of the platform: where the bootloader states a `signature`,
a step of the plan `signature` signs, once `cymenixos boot` has written the menu, every file of the
boot directory and of the directory of the menu with a detached signature `<file>.sig`, such as a
GRUB in a flash that checks signatures demands: the menu, every kernel and initramfs, the archive of
the early files, the font and the theme. It signs only a file whose signature is missing or older
than the file, so a card asks for a touch only for what changed, and it removes every signature
whose file is gone. Without a `signature`, the plan has no such step.

The step keeps no keyring: it creates one below `/run/cymenixos/signature` at every run, imports the
`public_keys` of the settings, lets `gpg --card-status` learn the keys of the card that is plugged
into the machine, signs with the key of the `signer`, and removes the keyring again, after its agent
and scdaemon have ended, whether the signing succeeded or failed, so no agent keeps a file system of
the installation busy. Its agent asks for the PIN of the card with `pinentry-curses` on the terminal
of the step, so a person types it where the step runs, such as in the session of `cymenixos deploy`.

Its keyring reaches the card through `pcscd`, with `disable-ccid` and `pcsc-shared` in
`scdaemon.conf`, since the daemon of the cards of the machine owns its reader and the session of
the person may use the card at the same time.

It asks for the PIN of the card once, on the terminal of `GPG_TTY` without its echo, and hands it to
every signature of the run through the loopback of the pinentry of gpg, so a run of many boot files
needs one PIN and a touch for each signature; the PIN stays in the memory of the run alone.

Where no card is plugged into the machine, and the person who runs the step through `sudo`
forwarded a gpg-agent of another machine to
`/run/user/<uid>/gnupg/S.gpg-agent.remote`, such as with `RemoteForward` of OpenSSH from the
machine the card is plugged into, and that agent responds, the step signs through it: it links the
socket of its keyring to that socket, starts no agent of its own, reads no card here,
and leaves the forwarded agent running when it ends. It reads the PIN once on its terminal, such
as the terminal of `ssh -t` on the other machine, and hands it to every signature through the
loopback of the pinentry, which only the standard socket of an agent admits, never its extra
socket, so the other machine forwards its socket `S.gpg-agent`. The card then asks for
the touch there, so a card plugged into another machine signs the boot files of
this one. A card plugged into the machine always signs first, so the step never depends on
another machine, and without a card and without a forwarded agent it ends with an error.

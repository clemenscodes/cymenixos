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

It asks for the PIN of the card once, in the graphical session of the person or else on the terminal
of `GPG_TTY` without its echo, and hands it to
every signature of the run through the loopback of the pinentry of gpg, so a run of many boot files
needs one PIN and a touch for each signature; the PIN stays in the memory of the run alone.

The step first gathers every file whose signature is missing or older than the file, and ends
without a prompt where there is none. It then signs with every card it reaches, side by side: the
card plugged into the machine, which `gpg --card-status` finds through a keyring of its own, and
every gpg-agent of another machine that answers, the one the person who runs the step through
`sudo` forwarded to `/run/user/<uid>/gnupg/S.gpg-agent.remote` and every one forwarded below
`/run/user/<uid>/gnupg-remote/<machine>/S.gpg-agent`, each through a keyring of its own whose
socket leads to that agent. The card here asks for its PIN once in the graphical session of the
person who runs the step through `sudo`, with `pinentry-gnome3` as that person on the first Wayland
display of their runtime directory and the bus of their session, whose prompter of gcr draws the
window, and only where that session gives no PIN, on the terminal of the step, and hands it to every
signature through the loopback of the pinentry. A forwarded agent asks for the PIN once with
`GET_PASSPHRASE` and the pinentry of its own machine on its own screen, since the request names no
terminal and no display of this machine, and the step hands that PIN to every signature through the
loopback of the pinentry, so a card that demands its PIN for every signature asks once. The
loopback needs the standard socket of the agent; an agent forwarded through its extra socket
refuses `OPTION pinentry-mode=loopback`, and the step then signs without the loopback, so that agent
asks for the PIN with the pinentry of its own machine as the card needs it and the signature works
through either socket. The prompt appears on every machine at once. Each signs into a directory of its
own, the first that signs every file wins, only its signatures reach the boot files, and the step
then ends the others, their `gpg` as well, so the pinentries of the other machines close: it stops
every process of the others from the top and kills them from the bottom, so a pinentry ends before
the program that reads its answer and never writes into a closed pipe, no process takes another
way, such as the prompt on the terminal, while the processes below it end, and no program, such as
`gpg-connect-agent`, reports a signal it caught, gives the terminal its echo back and stops the
agent of its own keyring, never a forwarded one. Where only one of them is there, it signs alone,
so the step never depends on another machine; without any, and where every card failed, it ends
with an error.

Where the bootloader states an `efi_signer`, as `grub_efi` does from the `signer` of the port
`system.startup.signature`, the step also signs every program of EFI among the boot files, such as
a kernel, with `sbsign` and the key and certificate of that signer, so the firmware starts it under
Secure Boot. It passes over every program that the certificate of the signer or one of the
`efi_certificates`, the certificates of the database of the port, already verifies, so a kernel
another authority signed, such as the kernel of CachyOS for EAC that the CachyOS EAC CA signed,
keeps that signature alone and is never signed again.
It signs GRUB on the EFI system partition the same way, `EFI/BOOT/BOOTX64.EFI` below the
`efi_system_directory` the bootloader names, `/efi` for `grub_efi`, so the card signs GRUB and every
kernel in one run and no image is signed by hand. `cymenixos switch` and `cymenixos boot` renew GRUB
on the partition before the plan runs, and keep a GRUB that differs from the one of the generation
only by its signature, so the card signs GRUB again only once it changed.
Where the engine of the signer is `pkcs11`, `osslsigncode` signs instead of `sbsign`, through the
PKCS#11 provider of OpenSSL, `pkcs11-provider`, and a configuration of OpenSSL of its own, so the
key of the signer is a URI of PKCS#11, such as `pkcs11:id=%02;type=private`, the slot 9c of a
YubiKey, whose touch policy may demand a touch for every signature. Every reachable card races:
the card plugged into this machine through `libykcs11` of yubico-piv-tool, and every card forwarded
by the role `keys.card` below `/run/user/<id>/p11-kit-remote/<machine>/pkcs11` that answers,
through `p11-kit-client.so`. Each card has a worker of its own that asks the agent of GnuPG of the
machine of its card for the PIN with GET_PASSPHRASE, the agent of the person on this machine for
the card plugged in here and the agent forwarded below `/run/user/<id>/gnupg-remote/<machine>`
for the card of that machine, so the pinentry appears next to the card, writes the PIN into a file
of the mode 0600 below `/run/cymenixos/signature/efi` that its own configuration of the provider
names, reads the certificate of its key from its card, and signs every pending program with it into
a directory of its own, so each card signs with its own key `db`. The first worker that signed
every program wins: its programs take the place of the unsigned ones, the other workers stop, and
the step removes every PIN and copy again. No PIN of a card ever comes from a terminal, and the
card the person touches signs, wherever the person works.

The step `boot_signature` follows every measured program of the bootloader, such as the sealing of
the host key of the early remote shell, so a start the card could not sign, because no card was
reachable, still has every key the TPM releases to it and stays reachable for its unlock. A
signature never changes what the firmware measures, since the Authenticode digest leaves the table
of certificates out.

# YubiKey

The adapter `yubikey` of the port `flavors.(flavor).security.tokens.hardware_token`: the YubiKeys
of Yubico that the accounts of the machine use. Its tools are programs of the generation: `ykman`
of yubikey-manager, yubikey-personalization, the Yubico Authenticator of yubioath-flutter,
yubico-piv-tool and the touch detector. GnuPG is the tool of the key agent of an account,
`preferences.(user).applications.keys.agent`, never of this adapter, and never a program of the
hierarchy below `/usr/bin`: every program that runs as root and reaches an agent of GnuPG, the
`card-pinentry` of `cymenixos` that requests a PIN under `sudo` from the agent of `SUDO_UID` and the
signature of the boot files, runs gpg by its path in the store, and the race of the cards of
`cymenixos` reaches the keys of PIV through `pkcs11_module` and pcscd, without GnuPG. Its interface states `libykcs11.so` of
yubico-piv-tool as its `pkcs11_module`, through which a program reaches the keys of the PIV
application of a YubiKey.

Two files of device rules give the account at a seat access to a key. `69-yubikey.rules` of
yubikey-personalization marks a key as a security token, which the login of the machine grants to
that account, so a challenge and response works from a program of the account. The rules of the
token readers, the file `60-scdaemon.rules` that Debian ships for the smart card readers a program
reaches through its own driver of CCID, mark every such reader. The adapter runs nothing as root when a key arrives or leaves: which key
of SSH an account offers for which YubiKey is a matter of the roles of that account, never of the
machine.

The touch detector is a service of the graphical session of every account. It notices when a key
waits for a touch to sign, to decrypt or to authenticate and offers that event on its socket below
the runtime directory of the account. It follows the setting `notifications` of the port: `presence` also shows a notification
on the desktop through the switch `YUBIKEY_TOUCH_DETECTOR_NOTIFY`, and `absence` shows none, so the
detector only offers the event on its socket. Where the port states neither, it shows a
notification where some user of its flavor has a notification service, through a center of
notifications or a panel that serves them, and none elsewhere. It never watches SSH: its watcher would move
the socket `SSH_AUTH_SOCK` of the agent aside and put a proxy in its place, and once that agent
restarts, as at a switch, the proxy reaches no agent, accepts no connection any more and leaves
every client of SSH waiting, `git` among them. The platform patches the detector with the switch
`YUBIKEY_TOUCH_DETECTOR_NOSSH`, which the service sets.

# YubiKey

The adapter `yubikey` of the port `flavors.(flavor).security.tokens.hardware_token`: the YubiKeys
of Yubico that the accounts of the machine use. Its tools are programs of the generation: `ykman`
of yubikey-manager, yubikey-personalization, the Yubico Authenticator of yubioath-flutter,
yubico-piv-tool, GnuPG and the touch detector.

Two files of device rules give the account at a seat access to a key. `69-yubikey.rules` of
yubikey-personalization marks a key as a security token, which the login of the machine grants to
that account, so a challenge and response works from a program of the account. `60-scdaemon.rules`,
the rules of Debian for the smart card readers that the daemon of GnuPG reaches without pcscd,
marks every such reader. The adapter runs nothing as root when a key arrives or leaves: which key
of SSH an account offers for which YubiKey is a matter of the roles of that account, never of the
machine.

The touch detector is a service of the graphical session of every account. It notices when a key
waits for a touch to sign, to decrypt or to authenticate, shows a notification through libnotify,
and offers the same event on its socket below the runtime directory of the account. It never
watches SSH: its watcher would move the socket `SSH_AUTH_SOCK` of the agent aside and put a proxy in
its place, and once that agent restarts, as at a switch, the proxy reaches no agent, accepts no
connection any more and leaves every client of SSH waiting, `git` among them. The platform patches
the detector with the switch `YUBIKEY_TOUCH_DETECTOR_NOSSH`, which the service sets.

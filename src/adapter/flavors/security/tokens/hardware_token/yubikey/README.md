# YubiKey

The adapter `yubikey` of the port `flavors.(flavor).security.tokens.hardware_token`: the YubiKeys
of Yubico that the accounts of the machine use. Its tools are programs of the generation: `ykman`
of yubikey-manager, yubikey-personalization, the Yubico Authenticator of yubioath-flutter,
yubico-piv-tool and the touch detector. GnuPG is the tool of the key agent of an account,
`preferences.(user).applications.keys.agent`, never of this adapter, and never a program of the
root below `/usr/bin`: every program that runs as root and reaches an agent of GnuPG, the
`card-pinentry` of `cymenixos` that requests a PIN under `sudo` from the agent of `SUDO_UID` and the
programs of signature of this adapter, runs gpg by its path in the store, and the race of the cards of
`cymenixos` reaches the keys of PIV through `pkcs11_module` and pcscd, without GnuPG. Its interface states `libykcs11.so` of
yubico-piv-tool as its `pkcs11_module`, through which a program reaches the keys of the PIV
application of a YubiKey, and hands the command `cymenixos` of the machine that module as
`PKCS11_MODULE`. `age-plugin-yubikey` is a program of the generation too, through which `sops` and
`age` reach the PIV of a YubiKey for the account that edits a file of secrets, and `libfido2`,
whose `fido2-token`, `fido2-cred` and `fido2-assert` the command `cymenixos` runs to reach the
FIDO2 of a YubiKey.

Two files of device rules give the account at a seat access to a key. `69-yubikey.rules` of
yubikey-personalization marks a key as a security token, which the login of the machine grants to
that account, so a challenge and response works from a program of the account. The rules of the
token readers, the file `60-scdaemon.rules` that Debian ships for the smart card readers a program
reaches through its own driver of CCID, mark every such reader. The rules `70-u2f.rules` of libfido2 give the group `plugdev`, which the
adapter offers in the channel `root`, access to the FIDO2 of every key, through which the login, the
module of PAM for U2F and the command `cymenixos` reach it. The adapter runs nothing as root when a key arrives or leaves: which key
of SSH an account offers for which YubiKey is a matter of the roles of that account, never of the
machine.

The touch detector is a service of the graphical session of every account. It notices when a key
waits for a touch to sign, to decrypt or to authenticate and offers that event on its socket below
the runtime directory of the account. It follows the setting `notifications` of the adapter: `true` also shows a
notification on the desktop through the switch `YUBIKEY_TOUCH_DETECTOR_NOTIFY`, and `false` shows none, so the
detector only offers the event on its socket. Where the adapter states neither, it shows a
notification where some user of its flavor has a notification service, through a center of
notifications or a panel that serves them, and none elsewhere. It never watches SSH: its watcher would move
the socket `SSH_AUTH_SOCK` of the agent aside and put a proxy instead of it, and once that agent
restarts, as at a switch, the proxy reaches no agent, accepts no connection any more and leaves
every client of SSH waiting, `git` among them. The platform patches the detector with the switch
`YUBIKEY_TOUCH_DETECTOR_NOSSH`, which the service sets.

For that, the adapter reads the channel `notifications` of the interface `linux`, which a center
of the notifications of a user and a panel that serves them itself offer. A channel orders nothing,
so the token depends on no panel and no center, and a panel that depends on a mail client, which
depends on a package manager that needs a secret, which age decrypts with this token, is no cycle.

Its interface also states its `decryption_program`, `yubikey_decryption`, the script
`decryption.sh`, which opens files of age sealed for the PIV of the YubiKeys of the accounts in one
attempt, through `cymenixos card decryption` with `libykcs11.so` and the client of p11-kit, so it
races every YubiKey the account that switches reaches. With `--start` no agent runs yet: it serves
the YubiKey plugged into the machine through the `standalone_server` of
`flavors.(flavor).security.tokens.smart_card`, where its flavor has one, which it ends when it
ends, and asks the PIV PIN on the console through `pinentry-tty`. For that, the adapter depends
optionally on the smart card of its flavor. An adapter that decrypts with the tokens of the flavor,
such as one of the secrets, reads this program from the interface of the port and knows nothing
of a YubiKey. Its `PINENTRY_PROGRAM` is the first of the `passphrase.prompts` it reads from the
channel `tokens`, such as the pinentry of an agent of keys, which asks the account at whatever
machine the account works, or else the console pinentry `pinentry-tty` itself, so the platform names
no pinentry.

The adapter realizes the `arrival.programs` offered in the channel `tokens`: where it reads any,
every account at a seat runs the service `token_arrival` from its first login, its
`arrival_program`, which reads every two seconds the interfaces of USB of the class of smart cards,
`0b`, below `/sys/bus/usb/devices`, and runs every arrival program of that account, the programs
offered for the entry of that user and those of offers that name no user, whenever that set
changes and is not empty, until every program succeeds or five times, so a token plugged in reaches
every program once, a token that a program cannot learn, such as a card of PIV alone for an agent of
OpenPGP, is not asked every two seconds without end, and no token is addressed while nothing
changes. An account without an arrival program waits without watching.

Its interface also states its `signature`, the two programs with which the signature of the start
signs with the YubiKeys, so no adapter of a signature knows a YubiKey.

`image_program`, `yubikey_image_signature`, the script `image_signature.sh`, signs the programs of
EFI of its arguments with Authenticode through `osslsigncode` and the PKCS#11 provider of OpenSSL,
`pkcs11-provider`, with a configuration of OpenSSL of its own, so the key of `--key` is a URI of
PKCS#11, such as `pkcs11:id=%02;type=private`, the slot 9c of a YubiKey, whose touch policy may
demand a touch for every signature. Every reachable card races: the card plugged into this machine
through `libykcs11.so`, where `pkcs11-tool` lists a YubiKey, and every card forwarded by the role
`keys.card` below `/run/user/<id>/p11-kit-remote/<machine>/pkcs11` that answers, through
`p11-kit-client.so`. Each card has a worker of its own that asks the agent of GnuPG of the machine
of its card for the PIN with `GET_PASSPHRASE`, the agent of the account on this machine for the card
plugged in here and the agent forwarded below `/run/user/<id>/gnupg-remote/<machine>` for the card
of that machine, so the pinentry appears next to the card, writes the PIN into a file of the mode
0600 below `/run/cymenixos/token_signature/image` that its own configuration of the provider names,
reads the certificate of the key of the URI from its card, and signs every program with it into a
directory of its own, so each card signs with its own key of `db`. A location may offer several cards
through one reader, such as two YubiKeys behind the pcscd that a deployment forwards: the worker of
that location lists every token of a YubiKey with `pkcs11-tool --list-token-slots` and lets each sign
in turn, with a PIN of its own, the certificate read from that token by its `--token-label` and the
key of the URI narrowed to that token by `serial=<serial>`, so the certificate and the key always
come from the same card and never from the first slot, until one card signed every program. The first worker that signed
every program wins: its programs replace the unsigned ones, the other workers stop, and
the program removes every PIN and copy again. No PIN of a card ever comes from a terminal.
Before it looks for a card, it sends `SCD KILLSCD` as the account to the agent of each location, the
agent of the account here, the one of `CARD_AGENT_SOCKET` and every forwarded one, since the
scdaemon of an agent retains its card for itself and `libykcs11.so` would find it taken.

`file_program`, `yubikey_file_signature`, the script `file_signature.sh`, writes the detached
OpenPGP signatures of the boot files with the OpenPGP key of a card. It retains no keyring: it
creates one below `/run/cymenixos/token_signature/file` at every run, imports the public keys of
`--public-key`, lets `gpg --card-status` learn the keys of the card plugged into the machine,
through `pcscd` with `disable-ccid` and `pcsc-shared` in `scdaemon.conf`, and removes the keyring
again, after its agent and scdaemon have ended, whether the signing succeeded or failed. It signs
with every card it reaches, side by side: the card plugged into the machine and every agent of
GnuPG of another machine that answers, the one the account that runs it through `sudo` forwarded to
`/run/user/<uid>/gnupg/S.gpg-agent.remote` and every one forwarded below
`/run/user/<uid>/gnupg-remote/<machine>/S.gpg-agent`, each through a keyring of its own whose
socket leads to that agent. The card here asks for its PIN once in the graphical session of the
account, with `pinentry-gnome3` as that account on the first Wayland display of their runtime
directory and the bus of their session, and only where that session gives no PIN, on the terminal
of `GPG_TTY` without its echo. A forwarded agent asks for the PIN once with `GET_PASSPHRASE` and the
pinentry of its own machine. Every worker hands its PIN to every signature through the loopback of
the pinentry, so a run of many files needs one PIN; the loopback needs the standard socket of the
agent, which the extra socket refuses, so every machine forwards its standard socket. Each signs
into a directory of its own, the first that signs every file wins, only its signatures reach the
files, and the program then ends the others from the top and kills them from the bottom, so a
pinentry ends before the program that reads its answer, gives the terminal its echo back and stops
the agent of its own keyring, never a forwarded one. Without any card, and where every card
failed, it ends with an error.

This program follows other rules than `gpg-signature`, which signs commits. It opens the window for a
PIN at every forwarded agent, whether or not a card is plugged into that machine. It looks for the cards
once, at its start, so a card plugged in later does not sign, and a card that is plugged in nowhere is not
awaited. Its windows do not name the card of a forwarded agent.

Every reader of PC/SC here gets a keyring of its own, `reader.<number>`, whose scdaemon reaches the
card of that reader alone: `reader-port <number>` with `disable-ccid` and `pcsc-shared`, through
the scdaemon of GnuPG with `foreign_code/scdaemon-single-reader.patch`, which `scdaemon-program`
of that keyring names. GnuPG signs through the keygrip of a key and takes the first card with
it, so two cards with the same key would always sign with the same card; one keyring
for each reader lets every card race with the same key, and the card touched first signs every boot
file. The number of readers comes from `SCD GETINFO reader_list`, and a reader without a card makes
no keyring. Before that, it sends `SCD KILLSCD` as the account to the agent of the account, since
the scdaemon of that agent retains its card for itself and the keyring of a reader would find it
taken.

Before any card here signs, the first card here checks the PIN without a touch: the program asks the
agent of the keyring of its reader for `SCD CHECKPIN <serial>` in the loopback of the pinentry. Where that
card answers `Bad PIN`, the program asks for the PIN again, and the prompt says that the PIN was
wrong and that every wrong PIN costs the card a try, through `SETERROR` of the graphical pinentry
or the error of `GET_PASSPHRASE`; only a PIN the first card did not refuse reaches the other cards
here, so no second card ever spends a try on a refused PIN. Where the check cannot run, the cards
sign as before, and a `Bad PIN` of their signature ends their worker. A forwarded agent whose
signature answers `Bad PIN` asks its own machine again in the same way. While the cards of a
machine sign, a window on that machine reads `Touch ONE blinking card for the boot files of
<host>.` and that a single touch signs every file, the graphical pinentry of the session here, or
`GET_CONFIRMATION` of its agent, and of every forwarded agent; it closes once a card signed or the
worker ends. Each of these requests sets `PINENTRY_USER_DATA` to `cymenixos-card-race`, so no agent
hands the window of its machine on to the others.

It reads the arrival programs and the prompts the selected adapters offer in the channel `tokens`
of the interface `linux`.
It offers its device rules in the channel `devices`, its services of the accounts in the channel
`account_services`, and its programs, group and command in the channel `root` of the interface
`linux`.

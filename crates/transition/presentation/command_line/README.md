# transition_presentation_command_line

The program `cymenixos`. A machine generation contains every flavor of the machine, each a flavor
generation `<machine generation>/flavors/<flavor>`. `cymenixos activate <entry>` activates the
flavor generation of an entry, a flavor generation or a file directly inside it such as its program
`activation`, while the machine starts, also one below the location of the generation in `/usr/lib`,
which it names by the path of the store its location records; `cymenixos hierarchy --location
<generation>` prints that location alone, a bare path without the prefix of its other lines, for the
writer of an image; `cymenixos boot <generation>` makes a machine generation the
one the machine boots next, with an entry in the menu for every flavor of every machine generation
of the profile and its default flavor as the first, and starts its program `boot`, so it also runs on
a machine that another system, such as NixOS, runs now; with `--root <directory>`, it makes the
generation the one the machine below that directory boots, such as the root an installation mounts
at `/mnt`: its profile, its boot files and its menu below that directory, and its program `boot` inside
it through `chroot`; `cymenixos switch <generation>` switches the running machine to a machine
generation whose change costs at most an activation, in the flavor that runs now where the
generation has it and in its default flavor where it does not; `cymenixos roll-back` switches to the
machine generation before the current one in the profile, or to the newest one where the current
one is not in the profile, with the same choice of flavor, and makes it the newest generation and
the default of the menu; `cymenixos next <flavor>
[<generation>]` chooses the entry the bootloader starts once at the next start, the newest
generation where it names none, by writing it into the environment of the bootloader, so a machine
reached from afar starts an older generation or another flavor without a hand at its menu; for a
flavor whose boot record names a `firmware_selection`, a flavor the firmware starts itself, it runs
that program instead with the generation as its single argument, and the program sets `BootNext` of
the firmware to the entry of that generation of that flavor; run by an account, it
runs itself again through `sudo` with the same flavor and generation, as root it selects the start
at once; `cymenixos home creation <home generation> <state directory>` writes the generation of a home with
the rights of whoever runs it, writing every file beside its path and renaming it over the path, and
removes every link and file of the home that the record in the state directory names and the home
generation no longer states; `cymenixos home activate <home generation>`, which the activation of
the machine runs with the rights of every account and the home of the machine, writes the generation
of the home the account runs now, its own where it has switched to one and the home of the machine
otherwise; `cymenixos home switch <home generation>` realises a generation of a home through the
package store, without privilege, roots it in the profile of the homes of the account and writes it;
`cymenixos home roll-back` writes the home that ran before the last switch, such as the home of the machine
after the first generation of the account; `boot` and `switch` resolve the generation they receive
to its path in the store, so a link to it, such as `result` of `nix build`, never reaches the
profile or the menu; each `home` request finds the state directory of the account at
`$HOME/.local/state/cymenixos`; `cymenixos rights <account>` lists every grant the account has in
the current generation, and `cymenixos rights --resource <resource>` every grant that reaches the
resource, one line each, such as `cymenixos: account alice: power.reboot, own grant, by
polkit_rule`, with its role, its condition and its mechanisms, as the manifest of the current flavor
generation states them. Every line starts with `cymenixos:`, and every error reaches the standard
error as `error: cymenixos: <cause>`, such as `error: cymenixos: change needs a reboot, use boot`,
and the program ends with the status 1, except a `switch` or a `roll-back` whose change costs more
than an activation, which ends with the status 3, so a script tells that the generation needs `boot`
and a restart from every other error without reading the text; the status 2 stays the one of an
argument the program does not take.

Without a generation, `cymenixos switch` and `cymenixos boot` build one first, as the account that
runs them and without privilege, so a private input of the flake reaches the agent of the keys of
that account. They build the flake that `--flake` names, or the directory of the variable `FLAKE`,
at the machine of the host name in `/etc/hostname` where the reference names no attribute after
`#`, such as `cymenixos switch --flake .#nani`, through `nom build` with `--accept-flake-config`
and every argument after `--`, such as `cymenixos switch -- --show-trace`. They compare the machine
generation that runs now with the new one through `nvd diff` and hand the new one to `sudo
cymenixos switch <generation>` or `sudo cymenixos boot <generation>`, so only the transition runs as
root, and end with its status. As root, such as through `sudo cymenixos switch`, they build
nothing and end with `error: cymenixos: build: refused as root, run without elevated privileges`. `--root` takes a
generation only.

`cymenixos switch <generation> --host <host>` switches another machine to a generation built here:
it copies the closure of the generation to the host, then runs `cymenixos switch <generation>`
there through `sudo -n`, as the account `--account` names, the account that runs the request by
default, at `--port`, 22 by default. The cards follow the owner wherever they are: the session of
the switch forwards the whole agent of GnuPG of the account, so a pinentry in loopback works, and
the socket of its server of the cards, each to the location below the runtime directory of the
account on the host where a card forwarded from this machine is plugged in, and every card and agent that
another machine forwards here, under the name of that machine, except those of the host itself.
The host answers no terminal: every PIN reaches the owner through pinentry, and the output of the
switch on the host reaches the standard output and error here as it runs.

`cymenixos install <generation>` installs the storage the generation declares and the generation
itself onto the real disks below `/mnt`; with `--report` it reports every layer and changes nothing,
ending with 0 where every layer is there, 4 where one is missing, 7 where one waits for a
migration and 5 where one contradicts. A contradicting disk is overwritten only once the account
types its serial at the terminal, or with `--overwrite <serial>` for exactly that disk; otherwise
the request ends with 5 before anything changes. `--key-file` names the key of the encrypted
partitions, `--passphrase-file` a passphrase every new encryption gains, and `--closure` the
directory of `closureInfo` of the generation. `cymenixos migrate <generation>` performs the
migrations the storage waits for, once the owner types `yes` or with `--confirmation`, and ends
with 2 without either; `--report` reports as `install --report` does. `cymenixos table <description>
<disk>` writes the table of a description onto an empty disk or image. `cymenixos boot` of a
generation whose change costs a migration or an installation on a running machine refuses it while
the storage does not agree with the generation.

`cymenixos deploy <host> <generation> --image <image> --closure <closure>` sends the image of a
system in memory to the running machine over SSH, restarts into it, through a one-shot entry of the
firmware where the machine has EFI variables and through kexec after the stop of the init
elsewhere, installs the generation, and
restarts the machine. With `--cold-start` the system in memory powers the machine off instead, and
the deployment wakes it by the magic packet of every interface that the machine declares to wake by
`magic_packet`, or fails before the installation where it declares none. Where the deployment enrolled the cards of the machine, it then waits for the
endpoint of the unlocking of the restarted machine, asks for the passphrase at the terminal and
for a touch of the card, and unlocks it as `cymenixos unlock` does, then waits up to five minutes
until the system of the machine admits the `--account` over SSH and opens a shell there, so one
request installs and opens the machine and ends in it. Where the system in memory of the same image already runs there, such as
after an install that broke off or from the stick `.#<machine>.memory_stick`, the deployment
continues in it without a new image, and where an older one runs, the new image starts from it.
Where the directory of `--flake` is a work tree of Git, the deployment copies it with its `.git`
and its modes to the same path of the installation, so the machine has the repository with its
history. The copy belongs to the account of the machine whose home contains its path, with that
account as owner and its own group as group, with the identifier the first start of the machine
allocates to it, whatever identifiers the client gave the files; a copy outside every home retains
the owners of the client; `install` takes such a copy with `--copy <source>:<target>`. The installation consents to overwrite every disk the declaration of the
generation names by its serial, since a deployment states the whole machine: a layer that agrees
with the declaration stays as it is, and a layer the declaration preserves as well, while every
other layer of those disks is written anew without a question. `cymenixos deploy <host> --flake <flake>#<machine>`
builds the generation, its closure and its image in memory from the machine of that flake first, as
the account that deploys. Where neither `--key-file` nor `--passphrase-file` is named and the
unlocking of the generation enrolls cards, `deploy` enrolls them itself: it reads the passphrase
through the `decryption` of the adapter of the secrets that claims the secret the factor of the
passphrase names, a program of the generation that races every card of the owner, here and
forwarded, PIN and touch,
or else asks for it twice at the terminal, makes the credential of the relying party of each card of
the declaration on every plugged card, and sends the key each card derives with its salt, one line
each, as the passphrase of the installation, so every plugged card opens the disks. It enrolls them
once the system in memory answers, and the cards plugged into that machine race beside the cards of
the client: its server of the card reaches the client as `the card in <host>`, and FIDO2 reaches its
keys over the session of the deployment, so the owner installs a machine with the cards plugged into
that machine alone. `--secret <source>:<target>` writes a file of
the account below the root of the installation and `--image-secret <source>:<target>` below the
root of the system in memory, such as its host key, and `install` takes `--secret` as well. The
installation reaches the card of the owner through the socket of pcscd it forwards, so a provision
decrypts the keys of the machine with the card of the owner who deploys. `--account` names the
account through which `deploy` reaches the running machine, `root` unless it names another, such as
an account of a machine of CymenixOS, whose SSH admits no root, who writes the image and starts it
through `sudo -n`.
`cymenixos wake <hardware address>` sends the magic packet of that address to port 9 of the
broadcast address `--broadcast`, or without it to the broadcast address of every network attached
to an interface that is up and broadcasts, as the adapter `proc_route` of the port
`BroadcastSource` reads them, and names them. A machine whose card has the wake `magic_packet`
starts, even where a tunnel takes the default route, through which `255.255.255.255` would leave.

`cymenixos enroll --salt <salt> --output <file>` makes a resident credential of the relying party
`--relying-party`, `cymenixos` unless it names another, on every card of FIDO2 plugged into the
client, a touch for each, which replaces a credential of the same relying party a card already
retains, so every machine names a relying party of its own. It reads the passphrase from the secret
`--passphrase-source` of the name `--passphrase-name` by running the program
`--passphrase-decryption` of the adapter of the secrets that claims it, which races every card of
the owner, here and forwarded, with their PIN and a touch and prints the passphrase,
or else asks for it twice at the terminal, and writes the key derived from the passphrase and the
hmac-secret of each card for the salt, one line for each card, to a new file of mode `0600`, which
`install` and `deploy` take with `--passphrase-file`, where every line gains a key slot of its own,
so every card opens the disks. Where the policy of the machine joins its firmware, `--firmware-image
<file>` names the image and `--firmware-measurement <file>` the script that measures it, the
`measurement` of the enrollment. `cymenixos unlock <host>` reads the challenge of the initramfs of the
machine over SSH at `--port`, 22 unless it names another, asks the owner for the passphrase at the
terminal, asks every card of the client for the hmac-secret of every card of the challenge and
sends the derived keys to `/bin/unlock` of the endpoint, so the machine opens its volumes with
nobody at its console and no key stored on it, from the passphrase the owner knows and a touch of
the card. Where the initramfs waits for a passphrase alone, its challenge is empty, and the unlock
sends the passphrase itself. Where a card of the challenge
also seals the secrets of the machine, the same touch yields the secret of its sealing, and the
unlock sends the sealing key beside the key of that card, so the machine opens its secrets
without asking any card again.

`cymenixos admit <host> --flake <flake>#<machine>` adds the plugged cards to the disks of a
machine that is installed and running, reached as `--account` at `--port` as `deploy` reaches it.
It builds the generation of the machine, reads the cards of its enrollment, decrypts the passphrase
as `deploy` does, and asks every plugged card for its hmac-secret, making the credential of the
relying party first on a card that retains none, so a card already enrolled retains its credential.
At least one plugged card must already open the disks, since only a key that opens a volume adds a
slot to it. It sends the key of every card to `cymenixos accept` on the machine, which reads them
from its standard input and runs the `addition` of the enrollment of its current generation, so
every volume gains a slot for each key that does not open it yet. Where the policy joins the
firmware, the keys derive from the flash the machine measures now, and `--firmware-image <file>`
adds the keys of the image in that file, measured here, to the same request, so a new image opens
the disks before it is written, and prints whether the flash measures as the image, so the same
request after the write shows what the flash contains.

`cymenixos revoke <host> --flake <flake>#<machine> --firmware-image <file>` removes the slots of a
former image. It derives the keys of the flash the machine measures now and those of the file from
one touch of each card, refuses a file that measures as that flash, and sends both to `cymenixos
discard` on the machine, which runs the `removal` of the enrollment of its current generation: no
slot is removed unless every key of the running firmware opens every volume. The `README.md` of the
factor `firmware` states the order of a change of the firmware.

`deploy`, `unlock`, `admit` and `enroll` reach the cards of the owner on every machine, whichever
machine the request runs on, and race them as the signature of the boot does: the card plugged in
here and every card a machine forwards here while its session of the account reaches this one, so a
request on a machine without a card answers with the card on the desk of the owner. A file of age
is decrypted through PKCS#11, with the card here and every card forwarded below
`$XDG_RUNTIME_DIR/p11-kit-remote/<machine>`, each asking for its PIV PIN through the agent of GnuPG
of its own machine, and the first card that decrypts wins. An hmac-secret or a credential of FIDO2
is asked of the cards here and, over SSH as `ssh <machine>`, of the cards of every machine below
`$XDG_RUNTIME_DIR/gnupg-remote` or `$XDG_RUNTIME_DIR/p11-kit-remote`, through `cymenixos card` on
that machine, so the touch and the FIDO2 PIN happen where the card is. The unlocking takes the
first machine whose cards answer, since any one card opens the disks, while `deploy`, `enroll` and
`admit` wait for every machine and take every card that answers, so every card reachable from the
desk of the owner opens the disks afterwards. Where only the card here is reachable, nothing races.

`cymenixos card secret --relying-party <relying party> --salt <salt>` asks every card of FIDO2
plugged into this machine for the hmac-secret of its credential of that relying party and prints
each as a line `cymenixos: secret <secret>`, with `--creation` it first makes the credential on a
card that retains none, and with `--collection` it waits for every card, where it otherwise takes the
first card that answers. `cymenixos card credential --relying-party <relying party>` makes the
credential on every card plugged in here that retains none and retains the credential of every other
card as it is; both ask only the cards here, all of them at once, and where their standard
input is no terminal, they end with it, so the client of a race stops them by closing the session.
`cymenixos card decryption <file>` races every card for the file of age and prints the secret byte
for byte to the standard output, and with `--location <location>`, `here` or the name of a machine whose
card is forwarded here, it decrypts with that card alone, as each worker of the race does. A file of
`sops` in JSON, whose metadata `sops.age` seals its key once for every recipient, yields that key,
the 32 bytes that open its values. `--identity <file>` decrypts with the keys of age of that file in
location of a card, for a machine without one, such as a gate. `--purpose <text>` states in the words
of the owner what the request is for, such as `the passphrase of the disks of oro`, and every
request of a card for a touch or a PIN and the one line once a card decrypted name that purpose
alone, never a file; without it the request names its file without the digest of the store, and
several files without a purpose are an error.

`cymenixos extract <document> <name> --key-file <file>` opens the value `<name>` of a document of
`sops` in JSON, the path of its keys joined by `/`, with the key in that file, which `card
decryption` unsealed, checks the digest of every value of the document, and prints the value byte
for byte to the standard output.

`cymenixos seal <file> --recipient <recipient>` asks the owner twice for a passphrase at the
terminal and encrypts it with age for every `--recipient`, such as the key of age in a slot of PIV
of each card of the owner, `age1yubikey1...`, into that file, which the factor of the passphrase
of a machine then names as its `passphrase`, so `deploy` and `enroll` decrypt the passphrase
the owner types only at `unlock`.

`cymenixos split <directory> --recipient <recipient>` reads a document of secrets as JSON from its
standard input, such as the output of `sops --decrypt --output-type json` of a file of sops, and
encrypts every value with age for every `--recipient` into a file of its own,
`<directory>/<name>.age`, where the name is the path of the value, its keys joined by `/`, such as
`email/me@example.org/password`. A number or a truth value becomes its text, and a list is an
error, since its items have no names. The plaintext exists only in the pipe and in the memory of
the command, so a machine that moves from sops to the adapter `age` of its secrets turns its file
into one file of age for each secret with one command and the card of the owner.

`cymenixos card recipients` reads the recipient of age of every key in a retired slot of PIV, the
slots where `age-plugin-yubikey` retains its keys, of the cards of the first location whose cards answer,
here or forwarded here, and prints the serial of each card with its recipient, `age1yubikey1...`;
it needs no PIN and no touch, since a public key is no secret. With `--location <location>` it reads that card alone, as each
worker does, and with `--identity <file>` of the decryption the recipients are the public keys of
that file.
`cymenixos card sealing <relying party> --passphrase-source <file> --passphrase-name <name>
--passphrase-decryption <program> --salt <salt>` yields the recipient of age of every card of the
owner for the secrets of a machine, the recipient the start of that machine opens with the
touch of its unlock. It decrypts the passphrase of the disks of the machine as `enroll` does, through
the program of decryption of the adapter of the secrets with the file and the name, which races
every card and asks for its PIN through pinentry, so nobody types the passphrase; then it asks
every card of FIDO2 the race reaches, here and on every machine that forwards its cards here, for
the hmac-secret of the relying party for the salt of the factor `fido2` and the salt of the sealing
together, one touch on each card, derives the sealing key of each card from the passphrase and its
second hmac-secret as the unlocking `cryptsetup` does, the SHA-256 of the passphrase, a newline and
the secret in base64, in hexadecimal, and prints each card as `cymenixos: card <fingerprint> seals
for <recipient>`, its fingerprint as the factor names it in `cards.<name>.fingerprint`. The
recipient is that of the identity of age of X25519 whose scalar is the sealing key, as the adapter
`age` of the encryption states; the identity itself is never printed. A machine whose unlocking
mixes in the digest of its firmware names its image with `--firmware-image <file>` and the script
that measures it with `--firmware-measurement <file>`. Without
`--salt` it asks the salt of the sealing alone and prints `cymenixos: a card seals for
<recipient>`, without a fingerprint.

`cymenixos card reseal <file>... --recipient <recipient>` adds recipients to files of age, such as
the recipients `card sealing` printed to the secrets of a machine. It reads the recipients of the
PIV of every card the race reaches, as `card recipients` does, and refuses before it decrypts
anything where a file names a recipient that neither those cards nor the requested recipients
cover, such as a card that is not reachable, a passphrase, or more recipients of X25519 than it
requests, since a stanza of X25519 never names its recipient. It then decrypts every file in one
race of the cards, so each card asks for its PIN once, and replaces each file atomically with the
same secret encrypted for the cards the file named and every requested recipient. The plaintext
exists only in the memory of the command.

`cymenixos card split <document> <directory> --kind <kind>=<file>` divides a sealed document whose lines are `<group>_<kind>=<value>`, such as the former secret of
the wifi of a machine, into one sealed file for each line. It decrypts the document in the race of
the cards, every card on every device here and forwarded here, as `card decryption` does, splits
the key of each line at its last `_` into its group and its kind, and seals the value for every
recipient into `<directory>/<group>/<file>`, the file each `--kind` names for its kind, with
the extension the encryption adds. A line whose kind no `--kind` names, a line without `=` or
`_`, a group or a file that leaves the directory, two lines of one file and a file that already
exists are errors before anything is sealed, so a division never replaces a file. The recipients are those of every card the race reaches, as `card
recipients` reads them, and the command prints the serial and the recipient of each card before it
seals anything; where it reaches no card, it refuses. Every `--recipient` replaces them with the
recipients it names. The plaintext exists only in the memory of the command and in the pipe to the
encryption, never on a disk.

The former secret of the wifi of a machine names the SSID of a network as `<network>_uuid` and its
passphrase as `<network>_psk`, which become `<network>/secret_name.age` and
`<network>/passphrase.age` beside the setting of the connection. In the directory of the
connections of each machine, the owner runs once, with the cards of the owner reachable:

```sh
cymenixos card split wifi.age . --kind psk=passphrase --kind uuid=secret_name
```

It seals for every card of the owner it reaches, so every card of the owner that should open the
new files is plugged in here or forwarded here. Once the new files decrypt, `wifi.age` leaves the
repository.

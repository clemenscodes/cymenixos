# transition_presentation_command_line

The program `cymenixos`. A machine generation contains every flavor of the machine, each a flavor
generation `<machine generation>/flavors/<flavor>`. `cymenixos activate <entry>` activates the
flavor generation of an entry, a flavor generation or a file directly inside it such as its plan
`activation`, while the machine starts; `cymenixos boot <generation>` makes a machine generation the
one the machine boots next, with an entry in the menu for every flavor of every machine generation
of the profile and its default flavor as the first, and follows its plan `boot`, so it also runs on
a machine that another system, such as NixOS, runs now; with `--root <directory>`, it makes the
generation the one the machine below that directory boots, such as the root an installation mounts
at `/mnt`: its profile, its boot files and its menu below that directory, and its plan `boot` inside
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
the firmware to the entry of that generation of that flavor; run by a person, it
runs itself again through `sudo` with the same flavor and generation, as root it selects the start
at once; `cymenixos place <home generation> <state directory>` places the generation of a home with
the rights of whoever runs it, writing every file beside its path and renaming it over the path, and
removes every link and file of the home that the record in the state directory names and the home
generation no longer states; `cymenixos home activate <home generation>`, which the activation of
the machine runs with the rights of every account and the home of the machine, places the generation
of the home the account runs now, its own where it has switched to one and the home of the machine
otherwise; `cymenixos home switch <home generation>` realises a generation of a home through the
package store, without privilege, roots it in the profile of the homes of the account and places it;
`cymenixos home roll-back` places the generation before the current one, and the home of the machine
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

Without a generation, `cymenixos switch` and `cymenixos boot` build one first, as the person who
runs them and without privilege, so a private input of the flake reaches the agent of the keys of
that person. They build the flake that `--flake` names, or the directory of the variable `FLAKE`,
at the machine of the host name in `/etc/hostname` where the reference names no attribute after
`#`, such as `cymenixos switch --flake .#nani`, through `nom build` with `--accept-flake-config`
and every argument after `--`, such as `cymenixos switch -- --show-trace`. They compare the machine
generation that runs now with the new one through `nvd diff` and hand the new one to `sudo
cymenixos switch <generation>` or `sudo cymenixos boot <generation>`, so only the transition runs as
root, and end with its status. As root, such as through `sudo cymenixos switch`, they build
nothing and end with `error: cymenixos: build: refused as root, run without sudo`. `--root` takes a
generation only.

`cymenixos install <generation>` installs the storage the generation declares and the generation
itself onto the real disks below `/mnt`; with `--plan` it reports every layer and changes nothing,
ending with 0 where every layer is there, 4 where one is missing, 7 where one waits for a
migration and 5 where one contradicts. A contradicting disk is overwritten only once the person
types its serial at the terminal, or with `--overwrite <serial>` for exactly that disk; otherwise
the request ends with 5 before anything changes. `--key-file` names the key of the encrypted
partitions, `--passphrase-file` a passphrase every new encryption gains, and `--closure` the
directory of `closureInfo` of the generation. `cymenixos migrate <generation>` performs the
migrations the storage waits for, once the person types `yes` or with `--confirmation`, and ends
with 2 without either; `--plan` reports as `install --plan` does. `cymenixos table <description>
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
allocates to it, whatever identifiers the client gave the files; a copy outside every home keeps
the owners of the client; `install` takes such a copy with `--copy <source>:<target>`. The installation consents to overwrite every disk the declaration of the
generation names by its serial, since a deployment states the whole machine: a layer that agrees
with the declaration stays as it is, and a layer the declaration preserves as well, while every
other layer of those disks is written anew without a question. `cymenixos deploy <host> --flake <flake>#<machine>`
builds the generation, its closure and its image in memory from the machine of that flake first, as
the person who deploys. Where neither `--key-file` nor `--passphrase-file` is named and the
unlocking of the generation enrolls cards, `deploy` enrolls them itself: it decrypts the passphrase
from the file of age the factor of the passphrase names with any card of the person, PIN and touch,
or else asks for it twice at the terminal, makes the credential of the relying party of each card of
the declaration on every plugged card, and sends the key each card derives with its salt, one line
each, as the passphrase of the installation, so every plugged card opens the disks. `--secret <source>:<target>` places a file of
the person below the root of the installation and `--image-secret <source>:<target>` below the
root of the system in memory, such as its host key, and `install` takes `--secret` as well. The
installation reaches the card of the person through the socket of pcscd it forwards, so a provision
decrypts the keys of the machine with the card of the person who deploys. `--account` names the
account through which `deploy` reaches the running machine, `root` unless it names another, such as
a person of a machine of CymenixOS, whose SSH admits no root, who places the image and starts it
through `sudo -n`.
`cymenixos wake <hardware address>` sends the magic packet of that address to port 9 of the
broadcast address `--broadcast`, or without it to the broadcast address of every network attached
to an interface that is up and broadcasts, as the adapter `proc_route` of the port
`BroadcastSource` reads them, and names them. A machine whose card has the wake `magic_packet`
starts, even where a tunnel takes the default route, through which `255.255.255.255` would leave.

`cymenixos enroll --salt <salt> --output <file>` makes a resident credential of the relying party
`--relying-party`, `cymenixos` unless it names another, on every card of FIDO2 plugged into the
client, a touch for each, which replaces a credential of the same relying party a card already
keeps, so every machine names a relying party of its own. It reads the passphrase from the file of
age of `--encrypted-passphrase`, which the cards of the person decrypt with their PIN and a touch,
or else asks for it twice at the terminal, and writes the key derived from the passphrase and the
hmac-secret of each card for the salt, one line for each card, to a new file of mode `0600`, which
`install` and `deploy` take with `--passphrase-file`, where every line gains a key slot of its own,
so every card opens the disks. `cymenixos unlock <host>` reads the challenge of the initramfs of the
machine over SSH at `--port`, 22 unless it names another, asks the person for the passphrase at the
terminal, asks every card of the client for the hmac-secret of every card of the challenge and
sends the derived keys to `/bin/unlock` of the endpoint, so the machine opens its volumes with
nobody at its console and no key stored on it, from the passphrase the person knows and a touch of
the card.

`cymenixos admit <host> --flake <flake>#<machine>` adds the plugged cards to the disks of a
machine that is installed and running, reached as `--account` at `--port` as `deploy` reaches it.
It builds the generation of the machine, reads the cards of its enrollment, decrypts the passphrase
as `deploy` does, and asks every plugged card for its hmac-secret, making the credential of the
relying party first on a card that keeps none, so a card already enrolled keeps its credential.
At least one plugged card must already open the disks, since only a key that opens a volume adds a
slot to it. It sends the key of every card to `cymenixos accept` on the machine, which reads them
from its standard input and runs the `addition` of the enrollment of its current generation, so
every volume gains a slot for each key that does not open it yet.

`deploy`, `unlock`, `admit` and `enroll` reach the cards of the person on every machine, whichever
machine the request runs on, and race them as the signature of the boot does: the card plugged in
here and every card a machine forwards here while its session of the person reaches this one, so a
request on a machine without a card answers with the card on the desk of the person. A file of age
is decrypted through PKCS#11, with the card here and every card forwarded below
`$XDG_RUNTIME_DIR/p11-kit-remote/<machine>`, each asking for its PIV PIN through the agent of GnuPG
of its own machine, and the first card that decrypts wins. An hmac-secret or a credential of FIDO2
is asked of the cards here and, over SSH as `ssh <machine>`, of the cards of every machine below
`$XDG_RUNTIME_DIR/gnupg-remote` or `$XDG_RUNTIME_DIR/p11-kit-remote`, through `cymenixos card` on
that machine, so the touch and the FIDO2 PIN happen where the card is. The unlocking takes the
first machine whose cards answer, since any one card opens the disks, while `deploy`, `enroll` and
`admit` wait for every machine and take every card that answers, so every card reachable from the
desk of the person opens the disks afterwards. Where only the card here is reachable, nothing races.

`cymenixos card secret --relying-party <relying party> --salt <salt>` asks every card of FIDO2
plugged into this machine for the hmac-secret of its credential of that relying party and prints
each as a line `cymenixos: secret <secret>`, with `--creation` it first makes the credential on a
card that keeps none, and with `--collection` it waits for every card, where it otherwise takes the
first card that answers. `cymenixos card credential --relying-party <relying party>` makes the
credential on every card plugged in here that keeps none and keeps the credential of every other
card as it is; both ask only the cards here, all of them at once, and where their standard
input is no terminal, they end with it, so the client of a race stops them by closing the session.
`cymenixos card decryption <file>` races every card for the file of age and prints the secret byte
for byte to the standard output, and with `--place <place>`, `here` or the name of a machine whose
card is forwarded here, it decrypts with that card alone, as each worker of the race does.

`cymenixos seal <file> --recipient <recipient>` asks the person twice for a passphrase at the
terminal and encrypts it with age for every `--recipient`, such as the key of age in a slot of PIV
of each card of the person, `age1yubikey1...`, into that file, which the factor of the passphrase
of a machine then names as its `encrypted_file`, so `deploy` and `enroll` decrypt the passphrase
the person types only at `unlock`.

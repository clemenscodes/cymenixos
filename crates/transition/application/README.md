# transition_application

The use cases of the transitions of a machine and every port they need. The cores below
`crates/transition/core` are private to this crate: every value that crosses a port is a type of
the application, translated from and into those of the cores, and no adapter and no presentation
names a core. A machine generation contains every flavor of the
machine, the configurations an account chooses at boot: its record `flavors` names them and the
default flavor, which is one of them, and every flavor generation is the directory
`flavors/<flavor>` inside it, with the records a generation has. `activate` reads the managed
entries of a flavor generation, expands every mirror into a directory and its links, replaces every
managed path completely, whatever an account changed by hand, removes every link and file the
generation no longer manages and retains every directory, records the expanded entries as the managed
entries, realizes the accounts with identifiers that never change, together with the group of the account
of every account and every group a membership names, each with its members, and marks the flavor
generation as the current generation. Where the flavor generation has a location in the hierarchy,
below `/usr/lib`, a start reads every record of it there and retains every package as it is written,
so a start reads nothing below `/nix`, and an entry below that location, such as the `init` of the
menu, names the generation by the path of the store that the locations of the packages record.
`hierarchy --location` prints the location of a generation. Every start first has the port
`package_store` protect the store against every write. `boot` copies the kernel and the initramfs of every flavor of
every machine generation of the profile and of the new one into `<boot directory>/files`, every file
named by its path below the store directory that the port `package_store` states, such as
`<hash>-linux-6.18-bzImage`, so a kernel that several
generations share is on the boot volume once. Before it writes, `BootSpaceRule` decides from the
bytes the missing files need, the free bytes of the mount point of the boot files and the bytes of
the files no generation names any more: it writes them where they fit, removes those stale files
where that suffices, runs the `growths` of the record `boot` through the port `volume_growth` while one
enlarges the volume, leaves out the oldest machine generation the `retention` of the boot files does
not retain, and refuses with the needed and the available bytes where nothing helps, before it removes,
writes or adds anything. Before its first write, it saves the directory of the boot files and the
directory of the menu, without the kernels and the initramfs below `files`, which a boot only adds,
into `/run/cymenixos/boot_snapshot`. It then starts the program `boot` of the default flavor of the
new machine generation, such as the archive of the early files its menu loads, writes the menu of
the bootloader and starts the program `signature`. Where any of them fails, such as a signature
without the card, it restores both directories from the snapshot, so the previous menu with its
valid signatures and the previous archive stay, and ends with the error. Only once all of them
succeeded does it add the new machine generation to the profile, so no menu ever names a generation
the profile does not root, then remove the snapshot and the files no entry names, where a file
`<boot file>.<suffix>`, such as the signature of a kernel, belongs to its boot file and stays or
goes with it, and remove the generations it left out from the profile. The new machine generation
is always the newest: one the profile already lists, as after a roll-back, moves to the end, so
the menu names every machine generation once, with an ordinal of its own, and the one booted
last is the default. The menu lists the machine generations newest
first and the default flavor first inside every machine generation, every entry titled with its
generation and its flavor, such as `cymenixos 3 of 5 gaming`, with the parameters of its record and
`init`, the activation of its flavor generation at its location below `/usr/lib`. Where the menu has a `firmware`, an entry of a flavor it
starts takes the entry template of the firmware and starts its entry `Boot####` instead, and
`boot` writes the list of firmware generations at the `list_path` of the firmware, every entry of
such a flavor with its boot number, at the same moment and in the same way as the menu. Where the
menu names an `environment` of the bootloader, `boot` writes it empty and `next` writes the entry
for the next start into it: its template filled with the entry and then with its filler, exactly
the bytes of its size, and a template longer than that size, or a filler that cannot reach it
exactly, is an error that leaves the environment as it was. The header
and the template of the menu come from
the default flavor of the newest machine generation, so its entry is the first one and the one the
bootloader starts where nobody chooses. A transition receives the `machine_root`: the root of the
running machine, or a directory such as `/mnt`, below which `boot` writes the boot files and the
menu, while the entries of the menu name every path as the machine sees it once it starts.
`switch` takes the flavor that runs now where the next
machine generation has it and the default flavor of that generation where it does not, refuses a
change that costs more than an activation, installs the boot entries, activates the flavor
generation and starts its program `switch`. `roll_back` switches to the machine generation before the
current one in the profile, with the same choice of flavor; where the current one is not in the
profile, as after a switch whose boot failed once it had activated, it switches to the newest
machine generation of the profile, the one the bootloader starts. `rights` reads the grants the manifest of the current flavor generation records and lists the
grants of an account or the grants that reach a resource, and a machine without a current
generation is an error. `home::creation` writes the generation of a home with the rights of
whoever follows it: it reads the managed entries the record `configuration` of the home
generation states, replaces every managed path completely, whatever the account changed by hand,
removes every link and file that the record retained in the state directory of the home names and the
home generation no longer states, retains every directory, and then retains the record of the home
generation in that state directory, in the file the port `record_reader` names for that record, so the next creation knows what this one managed. A home
without a retained record, such as the first one, removes nothing. `home::transition` chooses the
generation of a home an account runs, with the rights of that account, and retains its choice in the
state directory of the home: `homes/machine_home` links the home of the machine, every generation
the account switched to is a link `homes/home-<ordinal>-link` that the package store roots,
`homes/current_home` names the link of the generation of the account that runs now, or is absent
while the home of the machine runs, as `current::home` states it, and `home`
links the generation written last. `activate` links the home of the machine and writes the current
generation, `switch` realises a generation through the package store at the next link, writes it,
records the home it replaces as the link `homes/home-<ordinal>-predecessor`, which names the link
of that generation or `machine_home`, and makes it current, and `roll_back` writes the home that
predecessor names, so it returns to the home that ran before the switch even where an earlier
boot left links of a higher ordinal, the home of the machine where it names `machine_home`, which
removes `homes/current_home`, and the newest generation before the current one where a profile of
an earlier version records no predecessor; a roll back while the home
of the machine runs is an error. Every creation starts the program `activation` of the generation.
`machine_update` updates a machine from its configuration without privilege: it refuses to build
as root, since a private input reaches only the agent of the keys of an account, then realises the
machine generation of a configuration through the package store, the location a request names or
the default of the machine where it names none, compares the machine generation of the current
flavor generation with the new one through `generation_comparison` where a current generation
exists, and hands the new one to `privilege_elevation` for a `switch` or a `boot`, whose status it
returns, so a refused transition, such as a switch that needs a reboot, retains its status. Its
errors name the `UpdatePhase` that failed. The driven ports are `file_system`, `record_reader`,
`state_store`, `account_database`, `profile_store`, `program_runner`, which starts a program of a
generation as an executable, `package_store`, which realises a generation and roots it at a link
and realises the machine generation of a configuration, `generation_comparison` and
`privilege_elevation`, and a `composition` names them.
The synchronizer of the transition writes the entries, reads the cost of a change, starts the
program of a switch and finds the generation before a given one in the profile. The creation of
entries, which the synchronizer and the creation of a home share, reads what is at the path of every link,
decides with the synchronization of the domain what to remove and what to location, and conducts it
through the file system.

## The storage

The module `storage` is the bounded context of the storage of a machine, built with the building
blocks of `domain_driven_design_application` on the concepts below `crates/transition/core/storage`. The
`StorageService`, an application service, handles three commands and one query: the
`InstallationRequest`, which installs the storage a generation declares in `storage.json` on the
real disks, mounts it below `/mnt`, reads the paths `/mnt/nix/store` lacks from the
closure store, has the closure supply of its `ClosureSource` fill them, the running store, the
socket of a deployment or the network, registers the closure, and joins that store to its own until
it is written where the paths did not come from its own store, writes the key and boots the generation
there through a `Transition` rooted at `/mnt`; the `MigrationRequest`, which performs the
migrations a storage report waits for once the account confirms them; the `TableRequest`, which writes the
table of a description onto an empty disk or image, and writes nothing where the disk itself is
its partition; and the
`InspectionRequest`, the query that
walks every layer, yields the `StorageReport`, and changes nothing.

Every request walks the layers of the declaration in the order of the tree, the disks of every
pool, then the layer of every partition and its container, and the layers below the root, and asks
the `SettlementRule` of the domain for every layer. A container settles its encryption, then its
subpool with every volume in order, each volume followed by its own container, and then its file
system. The container of a partition has a copy on every disk of its pool, and the container of a
volume has a single copy on the device of the volume, which its encryption replaces with the
opened device for the subpool or the file system inside it. A disk that is its own partition
has no table to settle: the partition is the disk, and its container settles on the disk
as it would on a partition of a table. The walk retains the settlement tasks still to
settle in a work list, so subpools nest to any depth and no function calls itself. An installation inspects first. Where a disk contradicts, it names what
is on that disk through the report sink and asks the consent source; without consent for every
contradicting disk it refuses with `StorageContradiction` before anything changes, and a disk the
account consented to is the only one it overwrites. A pending migration refuses an installation,
and a new encryption whose key no factor retains refuses it too. Before an installation writes onto a
disk it may overwrite, a disk the request or the account consented to, it releases what it or an
earlier run that ended without its cleanup left open on the pools of that disk: it unmounts the
tree below `/mnt` and the EFI system partition of the boot code, then runs the closing tool of
every layer the declaration states there once, the deepest first, so a pool of ZFS is exported, a
group of LVM deactivated and every encryption closed before anything of the disk is erased. Every
closing tool leaves a layer that is not open as it is and prints a line for what it closes. At its
end, also after an error, the installation unmounts the tree below `/mnt` first and then closes
every opening it performed, in the reverse order, since a pool whose dataset is still mounted
stays imported and retains its encryption in use.

The `Deployment` boots a generation on the running machine and refuses one whose change costs a
migration or an installation while the storage on the disks does not agree with its declaration.
Before the boot or the switch it renews the code of the bootloader where the declaration states
some.

A disk or a partition that is absent may still appear, since the kernel and udev list it a moment
later. `device_search` asks the port `disk_finder` again every 250 milliseconds, for 15 seconds at
most, and its error names what is absent.

The driven ports of the storage live below `port/storage`, each a `DrivenPort`, so only an adapter
fills one: the declaration source, the disk finder, the partition table, the content reader, the
signature eraser, the layer tool, the consent source, the key store, the closure store, the mount
table, the tree copy and the report sink. `StorageComposition` names the adapter of every one
of them beside the ports of the transition.

`CardAccess` serves the request `cymenixos card`: it makes a credential, reads the secrets of the
cards for a challenge and decrypts a secret, through the ports `card_reader` and
`secret::decryption`, whose adapters the presentation chooses for the cards here alone, so another
machine that races its cards against this one asks this one through it. Its sealing asks the
passphrase of a machine through the program of decryption its `PassphraseSecret` names, as the
enrollment does, and every card of every location for the secret of
its factor and the secret of the sealing in one touch through `try_read_secret_pairs`, derives the
sealing key of each card as the start of the machine does, `derived_key` of the passphrase, the
sealing secret and the digest of the firmware where the machine names one, which `FirmwareImage`
measures with the script the declaration of the machine states, and yields the
fingerprint of each card with the recipient that `secret::encryption` derives from that key. Its
reseal reads the coverage of every file through `secret::encryption` for the recipients of the
cards and the requested ones, refuses before any decryption where a file would lose a recipient,
decrypts every file in one request and encrypts each for the recipients its coverage retains and every
requested one.

`SecretRetrieval` serves the request `cymenixos extract`: it opens one value of a document of
secrets with the key a card unsealed, through the port `secret::extraction`, which returns the
value as bytes, as the port `secret::decryption` returns the content of a sealed file. `RemoteUnlock`
sends the line that opens the disks: `key:` and the derived keys where the challenge names cards,
else the passphrase alone. A line of the challenge is the relying party, the salt and, where the
card also seals the secrets of the machine, the salt of the sealing, and, where the machine mixes in
its firmware, the word `firmware:<digest>`, whose digest joins both keys; a word without a digest is
an error before any card is asked. For such a card it asks the
card for both secrets in one touch through `try_read_secret_pairs` and sends, before the line of
the keys, a line `sealed:` with a word `<fingerprint>:<sealing key>` for every card, which the
machine retains in its keyring, so it opens its secrets without a further touch. The fingerprint is the first 16 hexadecimal digits of the SHA-256 of the secret,
and the sealing key is derived from the passphrase and the sealing secret as the key is derived
from the passphrase and the secret.

`SecretDivision` serves the request `cymenixos card split`: it decrypts a sealed document through
the port `secret::decryption`, reads every line `<group>_<kind>=<value>`, names the file of each
from its group and the file the request names for its kind, below the directory of the request,
through `secret::encryption`, refuses before it seals anything where a line is malformed, a kind
has no file, a path leaves the directory, two lines name one file or a file is already present
through the port `file_system`, and then seals every value for every recipient. No value is
written as plaintext, since the port of the encryption receives it in memory.
Before a division without recipients, the presentation reads the recipients of every card the
port `secret::decryption` reaches through `SecretDivision`, which refuses where it reaches none.

## The cards of FIDO2

`CardRace` reads the hmac-secrets of the cards and creates their credentials, through the single
steps of the port `card_reader`. With the reach `Everywhere` it races the cards here against those
of every machine that forwards its cards here and against the routes of the request, and with the
reach `Here`, a location in the race of another machine, it asks the cards here alone.

- Every card and every location is asked at the same time. With the gathering `Race` the first
  secret decides the race. A `Collection` with a count ends once that many cards answered, and one
  without a count takes every card once. The `decision` receives the outcomes and returns
  `RaceDecision::Open` or `Closed`, and the adapter asks it after every outcome. Once a race is
  closed, every card, every request on another machine and every request for a PIN ends, and no
  card is asked any more. In a collection with a count, a card here that still waits for its touch
  ends with the time of its touch.
- A card whose touch ran out or was refused is asked again after a pause of a second while the race
  is open. A location without a card lists its cards again every second, and the race says once
  that it waits. A card without the credential of the relying party is never asked again.
- Where the absence of the request is `Creation`, every card without the credential receives it,
  one card after another, since each asks for its PIN, and is then asked for its secret. A refused
  PIN is asked for again, with a prompt that says so, and a blocked one ends the request.
- One window of the port `CardNotice` tells the owner what to touch. A `Race` reads `Touch ONE card
  for <subject>.`, a collection with a count `Touch EVERY card for <subject>, one after another.`
  with the cards that answered and the cards still to touch, and one without a count asks for every
  plugged card. The window closes once the race ends, whatever its outcome, and a location in the
  race of another machine shows none.
- Where no location answers, the error names every location.

## The cards of PIV

`CardDecryption` decrypts the files of a request and reads the recipients of the cards through the
port `secret::decryption`. Its reach is the `Race` of every location, one `Location` as the worker
of a race, or an `Identity`, a file of keys instead of a card.

- The race starts a worker for the card here and for every forwarded one, names the locations it
  waits on once, and ends with the first worker that decrypts, or, for recipients, once the
  recipients answer the request. Every other worker is stopped then. A request for recipients says
  that it reads the keys, never that it waits, and names a card without a key of age by its serial.
- A location without a card is opened again every second and says once that it waits.
- A worker finds the tokens with a key of the files before it asks for anything, asks for the PIN
  once and logs in on the first of them. A refused PIN is asked for again, and a locked token ends
  the worker. Only a PIN the first token accepted reaches the others, and a token that refuses it
  stays out of the race, so no card spends a try on a PIN another card refused.
- Every token is asked for one touch, and a touch that came too late is asked for up to three more
  times. A window says what to touch from the request for the PIN until the worker has its answer.

## The typed passphrase

`passphrase_choice` asks for a new passphrase and for its repetition until both are equal, and the
prompt of the repetition then says that they differed.

## The waits of a deployment

`remote_deployment::host_wait` waits for the host through single probes of the port `remote_host`
and the port `clock`, and notes every step with its seconds in the `activity_log`. Between two
probes it pauses for two seconds.

| Wait | Its end |
|---|---|
| the host keys of the running system before the start | an answer, or the error of the third probe |
| the running system stops | another host key or none, or an error after two minutes |
| the system in memory answers | a session with its seeded key, whose generation is then checked, or an error with the last answer after ten minutes |
| the endpoint of the unlocking answers | its challenge, or an error with the last complaint after fifteen minutes; every new complaint is noted once |
| the installed system admits the account | a session, or an error after five minutes |
| the system in memory powers off, for a cold start | no host key any more, then a pause of 15 seconds, or an error after two minutes |

## The declaration of a storage

The storage a machine generation declares, as the command line reads it from the generation: the
`Declaration`, its disks by their roles and serials, its pools, its unlocking, the layers below its
root, the code of its bootloader and the name of the pool of its root.

A `Pool` names its disks by their roles and states the partition table of every role, a `Table` of
the core of the table, and the layer of every partition, a `PartitionLayer`: its name, its
number in the table and its `Container`. A `Container` is what a device contains: its `Opening`
where the unlocking opens it under a name of the device mapper, the tool of its shrinkage, and
either its `Subpool` with its `Volume`s, or its `FileSystem`, with the mount points of its
subvolumes and its `Replication`, `First` where the first disk of the pool has it, and `Every`
where every disk has a copy, as every copy of the EFI system partition. A `Volume` of a subpool
names its raw device and its tools and contains a `Container` of its own, so a volume opens at most
once on its raw device and contains a file system or a further subpool, nested to any depth.

Every layer states its `Tools`, the programs its adapter of the module system wrote: the probe, the
creation, the growth, the migration, the shrinkage, the mount, the opening and the closing, each
where the format has one. The domain never runs a tool and never reads its path: a `Tool` is the
name of a program that an adapter of the command line runs, so the decisions stay free of every
format.

The `Unlocking` states the `KeySource`, the path of the key file of its factor in the root, and its
`Overhead`, the bytes its header takes at the end of a partition it encrypts in situ. Its
`Enrollment` names the `Card`s of the unlocking and its `PassphraseSecret`, none or the `source`,
the `name` and the `decryption` of the secret of the passphrase, a `Tool` that prints the
passphrase when a deployment runs it with the source and the name. The
`BootCode` names its `DiskCode`, the program that writes the code of the bootloader for the BIOS
with the pool and the BIOS boot partition it fills, none where the code lives in the gap of a
table of MBR, its `SystemCode`, the tree of the EFI system partition with the pool and the partition
it fills, the tree of the boot files and the mount point of the boot files. The installation fills
exactly the partitions they name, on every disk of their pool, and knows no partition by a kind.

## The loss of an overwrite

What an overwrite of a disk destroys, so the command line names it to the account before it asks for
consent: the `Loss` of a disk by its serial, a `Content` for the disk itself and every partition on
it, each with its device, its `ByteSize`, the `Format` of its signature where it has one and its
`Label`. A content reads as one line, such as `/dev/vdb2 412.0 GiB ext4 "home"`, and a device
without a signature says so.

## The permissions

`permission` states the permissions a generation records: every effective grant with its principal, an
account or the identity of a service, the resource it reaches with its kind, its actions, the
description of its condition where it has one, the role it comes from where it comes from one,
and the mechanisms that realize it on the machine. A grant reads as the sentence an account reads,
such as `the account alice has audio.use through the role desktop, in an active local session,
by session_access_control_list`.

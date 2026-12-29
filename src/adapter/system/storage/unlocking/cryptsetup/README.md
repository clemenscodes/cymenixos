# Cryptsetup

The adapter `cryptsetup` of the port `system.storage.unlocking`: every encrypted location, a partition
or a volume, is a volume of LUKS that `cryptsetup` opens in the initramfs under the mapper name of
its location, such as `/dev/mapper/system-vault` for the partition `vault` of the pool `system` or
`/dev/mapper/system-disk-vault` for the volume `vault` below the partition `disk`, from the device
its provider states, such as `/dev/disk/by-partuuid/<identifier>` of a partition or
`/dev/mapper/<group>-<volume>` of a volume of LVM. The opening of a location is the work of the phase
`block_device` at the stage `opening` of its location, so it runs once the console has its layout, so
a passphrase is typed with the keyboard of the machine, once the device manager of the initramfs
has settled every device in the phase `devices`, so the links below `/dev/disk` exist, and once the
work of every shorter location and the presence of its own location have run, such as the activation of
the group of a volume. No opened device is seen by the firmware, so its `firmware_drivers` is
none.

The adapter realizes a policy that is a single factor, a disjunction of factors, or a conjunction
of a passphrase with a factor `fido2` or a disjunction of them, and so is its recovery, and it tries every factor of the policy and then every factor of the recovery, in their
order: a factor whose key is a file unlocks with that file in the initramfs, and a factor whose key
is typed requests it on the console. The attempts form nested programs of invocations, each of
which runs one factor and whose rescue is the program of the next one, so a key file that is
missing or wrong leads to the passphrase.
A factor `fido2` alone or in a disjunction is an error at its policy, since a card alone opens
no volume. A policy of another form, and a factor that is no entry of
`system.storage.unlocking.factors`, are
errors.

`cipher_modules` are the modules of the kernel the cipher of the volume needs, `xts` by default
for the default cipher `aes-xts-plain64`, and `discard_requests` is true when the volume
passes the discards of its file systems to the device, and false by default.

It offers its realization in the channels `drivers`, `root`, `early` and `devices` of the
interface linux. The running system receives the tools of `cryptsetup`, and its device manager the
rules of the device mapper, `device_mapper_rules` of the platform, so every unlocked volume is linked by the
identifier of what it contains. The modules of FireWire are blacklisted,
since a device on FireWire could read the memory of an unlocked volume.

The setting `format` states how an installation formats the volume: its `version`, LUKS2 by
default, its `cipher`, `aes-xts-plain64`, its `hash`, `sha512`, and its `key` with its `size`,
512 bits, and its `derivation`, argon2id, and its `identifier`, the UUID of the header of LUKS,
none by default, so the writer gives the volume the identifier of a disk that already exists and a
bootloader that opens the volume by that identifier finds it at once. An identifier names one
header, so it beside more than one encrypted partition is an error.

Its interface states its `writer`, the program `luks-writer`, which encrypts the content of a file
in location as a volume of LUKS in its `format`, with the key in the file it receives, through the
reencryption of `cryptsetup` that runs without the device mapper and without the journal of its
resilience, which a file in a build that is written anew on any failure does not need, and where it receives a third
file, adds every line of that file as a slot of its own, such as the passphrase the owner types
into a bootloader that opens the volume, so a writer of a disk encrypts
an image in the sandbox of a build. The volume retains its `overhead`, the last 32 MiB of the file,
for the header and the shift of the data, so the content fills the file apart from them. Its
`key_source` is the source of the first factor of the policy whose key is a file: the writer of
the disk fills that source with a random key, which needs no cost of derivation, so the key is
derived with the least memory and time the format admits.

The initramfs contains `cbc` among the modules of `modules.demand`: the module `encrypted_keys`,
which `dm_crypt` needs, requests the cipher `cbc(aes)` while it loads, and the kernel loads it
through `modprobe` of the image.

Its `installation` states `luks-probe`, which finds a header of LUKS through `signature-probe` and,
where the format states an identifier, compares it, and where the install names a key file, a
contradiction in every header that neither the whole file nor any of its lines as a key of its own
opens, so a header that the key of one card of a passphrase file opens agrees, and an install with consent encrypts anew a volume another
key locks, such as one an earlier install encrypted with another passphrase, `luks-creation`, which formats the device in
the `format` of the volume with the key file it receives at the least cost of derivation the format
admits, since that key is random, and adds every line of the file it receives as a slot of its
own at the full cost of its derivation, such as the key of each card `cymenixos enroll` wrote, and
which, where it receives no key file, since no factor of the policy is a file, formats the device
with the first of those lines at the full cost and adds the others, so no slot exists that no factor
opens, `luks-opening`, which opens the device as
`/dev/mapper/<name>` with the key file it receives, the whole file first and then every line of it
as a key of its own, or the passphrase cryptsetup requests, and
`luks-closing`, `luks-removal`, the `removal` of its `enrollment`, which reads the valid keys, an
empty line and the former keys from its standard input, and removes every slot a former key opens
once every valid key opens every volume, and refuses a former key that is valid,
`luks-addition`, the `addition` of its `enrollment`, which reads keys from its
standard input, one per line, and for every device it receives as an argument, or without one for
every open volume of LUKS, as `luks-removal` does, which `/sys/block/dm-*/dm/uuid`
names with `CRYPT-LUKS`, on every device below it, finds a key that opens the device with
`cryptsetup open --test-passphrase` and adds a slot at the full cost of its derivation for every
other key that opens nothing yet and tests that the new key opens it, so it is idempotent, and fails where no key opens a device or no
volume of LUKS is open, `luks-growth`, which grows an opened volume to its partition with
`cryptsetup resize`, without a key, since every opening, of the initramfs and of `luks-opening`,
states `--disable-keyring`, so the volume key stays in the table of the device mapper, from which
`cryptsetup resize` reloads it, and never in the keyring of the kernel, from which it would need a
passphrase again, and `luks-encryption`, its `migration`: where `luks-probe` finds a plaintext file
system of any format instead of a header, it ends with the status `migration` and names no format,
so the installer encrypts in situ only where the file system the machine declares there states a
`shrinkage`, and finds a contradiction everywhere else, and `luks-encryption`
encrypts the partition in location with `cryptsetup reencrypt --encrypt` in the `format` of the
volume, giving the header the 32 MiB at the end of the partition that the file system gave up
before, and adds the passphrase of the file it receives. Opening and closing leave a volume that is already open or closed as it is, `luks-closing` prints
`luks-closing: <name> closed` where it closes one, and
both run without the device manager of the system, as the initramfs does.

A partition of a pool of several disks has a copy on every disk, and the pool states every copy
with its role and its device. The copy on the first disk opens as `<pool>-<partition>`, every
other one as `<pool>-<partition>--<role>`, the `copy_mapper_name` of `platform.location_devices`, whose two dashes
retain it apart from a volume below the partition, such as `<pool>-<partition>-<volume>`. A volume
has one copy. Where a partition has more than one copy, a factor whose key is a file opens every copy with that
file in one program of busybox. A factor whose key is typed is always such a program: it retains the
named pipe `/run/cymenixos/unlocking` open, the `pipe` of its interface, asks
`Enter passphrase for <pool>-<partition>` on the console without its echo and writes what the
account types into that pipe, reads the first key that arrives there, from the console or from a
session of the endpoint, and gives it to cryptsetup for every copy, once for all of them. An empty
key asks again, and after three keys that open nothing the factor fails. A typed key alone writes an
empty challenge, `/run/cymenixos/unlocking.challenge`, beside the pipe, so a client tells it from an
endpoint that waits for nothing yet, and every such program removes the challenge with the pipe. A line `sealed:` followed
by words `<fingerprint>:<key>` is no key of a disk and spends no attempt: each word is the key of the
sealing of a card, in hexadecimal, which a client derived from the same touch as the keys of the
disks, and `keyctl` of keyutils writes it in the keyring of root in the kernel as
`cymenixos:sealed:<fingerprint>`, the `keyring_prefix` it offers in the channel `sealed_keys` of the
interface `linux`, followed by the fingerprint of the card, for an hour at most, where the secrets
of the system that starts find it, since the keyring outlives the switch to the root and the key
touches no file system. An invocation of the phase `completion` of the root, `sealing-key-removal`,
unlinks every such key once every publication of the secrets has read it. The opening of a location first waits for the device of every copy, by
an invocation of `test -e` that repeats for the retry of the devices of the storage, or, where the
location has several copies, by `copy_presence`, which goes on without the copies that are still
absent then. It ends once every copy that is there is open, so a subpool that spans the copies, such
as a pool of ZFS, starts after all of them, and a mirror starts from its remaining disk. The probe
`unlocking` fails in such a start. The phase `devices` creates the directory of the locks of cryptsetup, `/run/cryptsetup`,
before any location opens.

A machine with several encrypted partitions, such as a pool of the system on one disk and a pool of
data on another, asks once: the openings of the partitions follow one another, and the first key that
opens a partition, the typed key or the key a conjunction with cards derives, is retained in
`/run/cymenixos/unlocking.key`, readable by root alone, in the memory of the initramfs. Every later
partition tries that key first and asks only where it opens nothing, and an invocation of the phase
`completion`, after every partition, removes the file before the initramfs hands over.

A conjunction of a passphrase with cards is one attempt that asks for the passphrase as the
console does, and writes the challenge, the `challenge` of the `assertion` of every card factor, to
`/run/cymenixos/unlocking.challenge` beside the pipe. A passphrase from the console or a session
asks the cards through `card_secrets`, the `text` of that assertion, so the adapter knows no kind
of a card: for a factor `fido2`, every device of hidraw of FIDO that answers within a minute, as
the README of that factor states. The key of a slot is the SHA-256 of the passphrase, a newline and
each secret in base64, and where the conjunction names a factor `firmware`, a newline and the
digest its `measurement` prints for its image, in hexadecimal. The attempt measures the image before
it publishes its challenge, and every line of that challenge ends with the word `firmware:<digest>`,
so a client derives the same key. A measurement that fails leaves that word without a digest, and no
key is derived. So the passphrase alone opens nothing, and
neither does a card. Where the card states a `sealing`, its assertion answers a second secret in the
same touch, and the key of the sealing is derived from it as the key of the slot is from the first;
once the key of a card opens the location, the attempt writes the key of the sealing of that card in
the keyring as a line `sealed:` does, by the fingerprint of the card, the first 16 hexadecimal
digits of the SHA-256 of its first secret in base64, so the start opens the secrets of the machine
without a further touch and without a PIN. The channel `sealed_keys` states beside the prefix the
`recipients` every card of a conjunction names in its `sealing`. A line `key:` followed by keys, which a client derived with its own card,
opens the volume with those keys directly. The initramfs then contains the `contents` of every
assertion and loads the `modules` of every factor of the conjunction, such as `usbhid`,
`hid_generic`, `xhci_pci` and `ehci_pci` of a card and `spi_intel_pci` of the firmware, so the card
of the machine answers. A card factor without an assertion realizes no conjunction.

Where a policy or its recovery is such a conjunction, its interface states the `early_opening` of
the first, for an image that starts without the store, such as an image of the bootloader that opens the disks before it starts the kernel:
the text writes the challenge to `/run/unlocker.challenge`, derives the keys as the initramfs does,
asking the console for a touch for `the disk`, and defines `open_locations`, which asks `Passphrase:`
three times at most, and for every key tries every device of `/sys/class/block` that has a header
of LUKS, dumps its volume key with `luksDump` into `/run/cymenixos/volume/<identifier>.key` below
the directory it receives, opens the device as `unlocker<number>` with that volume key, and
succeeds where it opened one, writing the key of the sealing of the card that opened it to
`/run/cymenixos/sealing/<fingerprint>` below the same directory. The initramfs of the machine then
opens every copy with the volume key it finds there, writes every key of the sealing it finds there
in the keyring, and asks nothing. Its `programs` are `cryptsetup` of its part `early_programs` and
the `programs` of every assertion, and its `kernel` the device mapper, dm-crypt and the ciphers and
digests that cryptsetup asks the cryptography of the kernel for, with the `kernel` of every factor
of the conjunction.

It reads the encrypted locations the selected adapters offer in the channel `unlocking` of the
interface `linux`.

Where it opens an encrypted location, it offers in the channel `probes` of the interface `linux` the
probe `unlocking`, the program `cryptsetup-probe`, which finds every copy it opens opened as LUKS2.

Where it unlocks something, it offers in the channel `emulation` the prompts at which it asks for the passphrase, `Passphrase: ` and `Enter passphrase for`, and the report `No key opens` with which it refuses a key.

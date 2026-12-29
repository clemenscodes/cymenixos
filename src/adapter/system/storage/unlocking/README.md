# Unlocking

The port `system.storage.unlocking`: the one policy of factors that unlocks everything the machine
encrypts. Its `policy` and its `recovery`, which the start tries once the policy has failed, are
values of `src/core/authentication`, and every factor they name is an entry of
`system.storage.unlocking.factors.(factor)`, by the name of the entry.

Its adapter reads every encrypted location from the channel `unlocking` of the interface `linux`, a
partition or a volume at any depth, as its `location`, the names
of its pool, its partition and every volume along its path, such as `[ "system" "disk" "vault" ]`,
with the device of every copy, from what
contains it: a partition from its pool, which states a copy on every disk, and a volume from its
subpool. The provider states the device, so the unlocking builds no path of its own. Its
interface states the opened devices of every location by the key of the location, its names joined by
dots, such as `system.disk.vault`, one for every copy. The initramfs opens a location in the work of
its phase `block_device` at the stage `opening` of the location, after the presence of the location and
the work of every shorter location, so the device of every copy exists once the opening begins. The
provider requires a reader of that channel: a location that is encrypted on a machine without an
unlocking is an error at `<node>.realization.unlocking` of the provider that states it, such as
`system.storage.pools.<pool>.realization.unlocking`.

The opened device of a location follows from the location alone, as `opened_device` of
`platform.location_devices` decides it on Linux: `/dev/mapper/<names joined by dashes>`, such as
`/dev/mapper/system-disk-vault`, so a subpool below an encrypted volume, which depends on no
unlocking, finds its device by the location alone, and its assembly at that location follows the
opening.

Its interface also states its `writer`, where its adapter can write an encrypted partition into a
file without a running kernel: the `program` that encrypts the content of a file in location with the
key in the file it receives, the `overhead`, the bytes of the file the format retains for itself, and
the `key_source`, the source on the machine of the key a factor reads from a file, which the writer
of a disk fills with the key it formats the partition with.

Its interface also states its `installation`, where its adapter installs the encryption on a real
device: the `probe` of a device, the `creation`, which formats a device with the key in a file and
adds the passphrase of a second file where it receives one, the `opening` of a device under a name
with a key file or the passphrase the owner types, the `closing` of that name, and the `key_source`
of the writer, which an installation fills with the key it formatted the partition with, and the
`growth`, which grows the opened volume under its name to its device once the device grew, a
partition or a volume, as the chain of growth of a volume runs it,
with a key file where it receives one, or none where the format cannot grow, and the `migration`,
which encrypts a device that contains a plaintext file system in location, once that file system gave
up the `overhead` of the writer at its end, and its `enrollment`, none unless a policy joins a
passphrase with cards: the `cards`, each its `relying_party`, its `salt`, its `card_fingerprints` and its `sealing`, none
or the `salt` of the second secret from which the client derives the key of the sealing of the card,
the names of the cards that answer it with their fingerprints, the
`passphrase`, none or the secret the factor of the passphrase names, with its `source`, its `name`
and the `decryption` of the adapter of the secrets that claims it, the program that `deploy` and
`enroll` run to read the passphrase, racing every card here and forwarded, and the `addition`, a
program that reads keys from its standard input, one per line, and gives every open volume a slot
for each key that does not open it yet, once one of the keys opens it, so `cymenixos deploy`
enrolls the cards and `cymenixos admit` adds a card to a machine that is installed. Its `firmware`,
none unless the policy joins the factor `firmware`, states the `source` of the image on the machine
and the `measurement`, the path of the script that prints the digest of an image, and its `removal`
is a program that reads the valid keys, an empty line and the former keys from its standard input
and removes the slots of the former keys, once every valid key opens every open volume.

Its interface states its `pipe`, the named pipe in the initramfs through which a typed key reaches
the unlock from the console or from a session of its `endpoint`, the early remote shell of the port
`system.storage.unlocking.endpoint`, which writes one key per line into it, and beside it the file
`<pipe>.challenge`, which exists while the unlock waits for a key and states what it asks, so an
endpoint knows the unlock only through these two paths. An adapter that takes the keys of sealed files of secrets
through that pipe and writes them where the secrets of the system that starts find them states
so on its platform, such as the channel `sealed_keys` of the interface `linux`, never in this
interface.

Its interface states its `early_opening`, none unless its adapter opens the encrypted locations in an
image that starts without the store, such as an image of the bootloader that opens the disks before it starts the kernel: the
`text` of the shell that defines `open_locations`, which requests the factors of the policy on the
console, opens every encrypted device it finds and leaves what the initramfs of the machine needs
to open them again below the directory it receives as its first argument, which the image hands to
the kernel it starts; the `programs` that text calls, linked statically, which the image writes at
`/bin` by their names; and the `kernel`, the options and the code the kernel of such an image
builds in for the opening and its factors. So the image knows neither the format of the encryption
nor the kind of a factor.

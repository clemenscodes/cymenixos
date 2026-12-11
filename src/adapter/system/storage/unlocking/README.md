# Unlocking

The port `system.storage.unlocking`: the one policy of factors that unlocks everything the machine
encrypts. Its `policy` and its `recovery`, which the start tries once the policy has failed, are
values of `src/core/authentication`, and every factor they name is an entry of
`system.storage.unlocking.factors.(factor)`, by the name of the entry.

It receives every encrypted place, a partition or a volume at any depth, as its `place`, the names
of its pool, its partition and every volume along its path, such as `[ "system" "disk" "vault" ]`,
with the device of every copy and the early step after which that device exists, from what
contains it: a partition from its pool, which states a copy on every disk, and a volume from its
subpool. The contributor states the device, so the unlocking builds no path of its own. Its
interface states the opened devices of every place by the key of the place, its names joined by
dots, such as `system.disk.vault`, one for every copy, each with the early step that opens it. The
reception is required: a place that is encrypted on a machine without an unlocking is an error of
the contribution that states it.

The opened device of a place follows from the place alone, as `opened_device` of
`src/core/storage` decides it: `/dev/mapper/<names joined by dashes>`, opened by the step
`unlocking <names joined by dashes>`, such as `/dev/mapper/system-disk-vault`, so a subpool below
an encrypted volume, which depends on no unlocking, follows the same step.

Its interface also states its `writer`, where its adapter can write an encrypted partition into a
file without a running kernel: the `program` that encrypts the content of a file in place with the
key in the file it receives, the `overhead`, the bytes of the file the format keeps for itself, and
the `key_source`, the source on the machine of the key a factor reads from a file, which the writer
of a disk fills with the key it formats the partition with.

Its interface also states its `installation`, where its adapter installs the encryption on a real
device: the `probe` of a device, the `creation`, which formats a device with the key in a file and
adds the passphrase of a second file where it receives one, the `opening` of a device under a name
with a key file or the passphrase a person types, the `closing` of that name, and the `key_source`
of the writer, which an installation fills with the key it formatted the partition with, and the
`growth`, which grows the opened volume under its name to its device once the device grew, a
partition or a volume, as the chain of growth of a volume runs it,
with a key file where it receives one, or none where the format cannot grow, and the `migration`,
which encrypts a device that contains a plaintext file system in place, once that file system gave
up the `overhead` of the writer at its end, and its `enrollment`, none unless a policy joins a
passphrase with cards: the `cards`, each its `relying_party`, its `salt` and its `card_fingerprints`,
the names of the cards that answer it with their fingerprints, the
`passphrase_source`, the file of age the factor of the passphrase names, and the `addition`, a
program that reads keys from its standard input, one per line, and gives every open volume a slot
for each key that does not open it yet, once one of the keys opens it, so `cymenixos deploy`
enrolls the cards and `cymenixos admit` adds a card to a machine that is installed.

Its interface states its `pipe`, the named pipe in the initramfs through which a typed key reaches
the unlock from the console or from a session of its `endpoint`, the early remote shell of the port
`system.storage.unlocking.endpoint`.

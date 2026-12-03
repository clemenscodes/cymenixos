# Unlocking

The port `system.storage.unlocking`: the one policy of factors that unlocks everything the machine
encrypts. Its `policy` and its `recovery`, which the start tries once the policy has failed, are
values of `src/core/authentication`, and every factor they name is an entry of
`system.storage.unlocking.factors.(factor)`, by the name of the entry.

It receives every encrypted partition, with the names of its pool and of the partition and its
identifier, from the pool of the partition, and its interface states the opened device of every
such partition by the identifier of the partition, with the early step that opens it.

Its interface also states its `writer`, where its adapter can write an encrypted partition into a
file without a running kernel: the `program` that encrypts the content of a file in place with the
key in the file it receives, the `overhead`, the bytes of the file the format keeps for itself, and
the `key_source`, the source on the machine of the key a factor reads from a file, which the writer
of a disk fills with the key it formats the partition with.

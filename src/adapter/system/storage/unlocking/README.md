# Unlocking

The port `system.storage.unlocking`: the one policy of factors that unlocks everything the machine
encrypts. Its `policy` and its `recovery`, which the start tries once the policy has failed, are
values of `src/core/authentication`, and every factor they name is an entry of
`system.storage.unlocking.factors.(factor)`, by the name of the entry.

It receives every encrypted partition, with the names of its pool and of the partition and its
identifier, from the pool of the partition, and its interface states the opened device of every
such partition by the identifier of the partition, with the early step that opens it.

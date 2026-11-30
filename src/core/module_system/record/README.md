# Record

The record of a value is its canonical text along its type. The record fills the value with its
defaults first, and a structure writes its name and its fields in their order and leaves out
every field whose value equals its default filled the same way, so a value has one record
whatever defaults it states, at any depth. `digest` is the SHA-256
of the record and names the value, so two equal selections are one node of a build.

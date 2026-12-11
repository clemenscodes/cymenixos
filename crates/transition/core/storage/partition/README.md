# transition_core_storage_partition

A partition as a description states it: its name, its identifier, its type code and its
preservation. The type code is the type the partition table records for it, a GUID of GPT or a
byte of MBR, as the machine declares it, kept in lower case; no part of the domain derives it from
a kind, a name or a mount point. A partition of this system is a creation with a
size, which the table places; a foreign partition belongs to another system, already exists, and
keeps its place and its size. An identifier is kept in lower case, so two spellings of the same
identifier are equal.

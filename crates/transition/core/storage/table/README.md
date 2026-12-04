# transition_core_storage_table

A partition table as a description states it: its scheme, its identifier, its reference and its
partitions in the order of the disk. The reference states how a partition of the description is
matched with the partitions of the disk where the scheme stores identities: by its `identifier`,
the default, or by its `label`, its name, for a disk whose identifiers another installer chose.

A scheme is the kind of a table, stated by its properties and never by the name of a format: its
designation, how its partitions are identified, the sectors it reserves at the end of the disk,
how many slots it offers before a partition becomes an extension, the sector no partition may end
beyond, and the type code of every kind of partition it accepts. A kind without a type code is a
kind the scheme refuses. The identity of a partition is either stored in the table with its name,
or follows from its position. Type codes are kept in lower case.

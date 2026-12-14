# transition_core_storage_table

A partition table as a description states it: its scheme, its identifier, its reference and its
partitions in the order of the disk. The reference states how a partition of the description is
matched with the partitions of the disk where the scheme stores identities: by its `identifier`,
the default, or by its `label`, its name, for a disk whose identifiers another installer chose.

A scheme is the kind of a table, stated by its properties and never by the name of a format: its
designation, how its partitions are identified, the sectors it reserves at the end of the disk,
how many slots it offers before a partition becomes an extension, with the type code of that
extension, and the sector no partition may end beyond. Every partition brings its own type code.
The identity of a partition is either stored in the table with its name, or follows from its
position.

The carrier of a scheme names where its partitions live: a `Table` written onto the disk, or the
`Disk` itself, whose single partition is the entire disk. A disk that is its own partition has no
table to place, compare or write, so the next layer, such as a header of LUKS, rests on the disk
itself, and that layer alone finds whether the disk agrees with the declaration.

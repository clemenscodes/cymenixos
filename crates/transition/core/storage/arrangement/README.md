# transition_core_storage_arrangement

The decisions of the layout. A `layout` writes the partitions of a table on a disk: every created
partition starts at the first boundary of 1 MiB after its predecessor, inside the free span before
the next foreign partition, and a foreign partition retains the extent, the type, the identifier
and the name the inventory states. An
amount is rounded up to whole sectors, a share is that share of the free span rounded down to
whole MiB, and a share of 100% ends at the end of its span. Where a scheme has fewer slots than
partitions, the last slot becomes an extension that spans the rest of the disk, and every
partition after it starts on the next boundary after the sector its predecessor ends on, which
leaves room for its boot record. Every refusal is an error that names the partition and the
quantities in their units.

A `comparison` writes the table the same way and sets the result against the inventory. Where
the scheme stores identities, a partition is matched with an entry by its identifier, or by its
name alone when the reference of the table is its label, so the identifiers of the disk do not
matter; a positional scheme matches by identifier. Every
partition is present, absent, in growth or in contradiction, an entry that no partition names is
in contradiction, and the verdict sums up the states.

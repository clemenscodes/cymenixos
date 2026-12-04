# The cases of the mbr

Every case runs the implementation of the adapter `mbr` with plain values in place of its packages
and ports, and compares the numbers of primary and logical partitions, the identifiers from the
signature of the disk, the BIOS boot partition it leaves out, the EFI system partition and the
error of a foreign partition with the expectation.

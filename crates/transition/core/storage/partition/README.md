# transition_core_storage_partition

A partition as a description states it: its name, its identifier, its kind and its preservation.
The kind is `data`, `bios_boot` or `efi_system`. A partition of this system is a creation with a
size, which the table places; a foreign partition belongs to another system, already exists, and
keeps its place and its size. An identifier is kept in lower case, so two spellings of the same
identifier are equal.

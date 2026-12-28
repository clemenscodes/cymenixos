# transition_infrastructure_storage_declaration_source_json_file

The adapter of the port `declaration_source` that reads the storage a machine generation declares
from the file `storage.json` inside that generation and turns it into a `Declaration`. A
generation without that file declares no storage, and the adapter reports its absence. The file
names the pool of the root, the disks by their roles, serials and namespaces, the pools with the
partition table of every role and the layer of every partition, the unlocking, the layers below
the root and the code of the bootloader. Every layer states its tools as an object whose keys are
`probe`, `creation`, `growth`, `migration`, `shrinkage`, `mount`, `opening` and `closing`; a key
that is missing and a key that is null both mean the layer has no such tool. A file system states
its mount points and its replication, `first` or `every`.

A partition states its `name` and its `number` beside its container: its `openings`, each a
`mapper_name` and the opened `device`, its `subpool`, its `file_system` and its `shrinkage`. A
subpool states its `tools` and its `volumes`, and a volume states its `name`, its raw `device`
and its `tools` beside the same container, so a volume opens on its raw device and contains a
further subpool, nested to any depth. The adapter turns this tree into the domain without a
function that calls itself: it flattens the documents into a list of rows by a work list, every
row of a volume naming the position of the row of its parent, and builds the containers from the
last row back to the first, so every volume is complete before its subpool takes it.

The partition table of a role is the same description the module system writes for a table, and
the adapter also reads such a description alone from a file of its own: its
`table`, `gpt`, `mbr` or `entire_disk`, its `identifier`, its `reference`, `identifier` where it is absent or
`label`, and its `partitions` in the order of the disk, each with its `name`, `identifier`, `type`,
the type the table records for it as the machine declares it, `size` and `preservation`. The
adapter turns `gpt` and `mbr` into their schemes: a GUID partition table reserves its backup header
and 16 KiB of entries at the end of the disk and stores the identifier and the name of every
partition; a master boot record has four slots, an extension of type `5`, partitions identified by
their position and no partition that ends beyond sector 2^32; an `entire_disk` has the disk
itself as its carrier, with no table and no partition of its own, since its single partition is the disk.
Every partition retains the type it
states, and no scheme derives a type.

A file that cannot be read, an unknown field anywhere in the document, an unknown reference or
replication, and a size that is neither an amount nor a share are errors that name the file or
the partition and the cause.

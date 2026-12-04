# transition_core_storage_inventory

The partition table a disk has now, as its adapter reads it. An inventory is either the absence
of a table, or a table with its designation and its entries. Every entry states the node of its
partition, its position in the table, its extent, its type code, its identifier and, where the
table stores one, its name. An entry is looked up by its identifier, by its name or by its
position. Nothing here assumes a block device: the entries of an image file are entries alike.

# transition_adapter_storage_partition_table_sfdisk

The adapter of the port `partition_table` that reads and writes partition tables with `sfdisk`.
The size of a block device comes from `blockdev --getsize64` and its sector size from
`blockdev --getss`; a regular file, such as the image of a disk, is a disk of its length with
sectors of 512 bytes.

The inventory of a disk is the output of `sfdisk --json`. A disk without a recognized partition
table, and an empty output, are the absence of a table. The label `gpt` keeps its designation and
every partition its `uuid` and `name`; the label `dos` becomes the designation `mbr`, and every
partition is identified as Linux identifies it, the disk signature without `0x` in lower case, a
hyphen, and its position as two hexadecimal digits, such as `8f3c0d2e-05`. The position of a
partition is the number at the end of its node, whether the node is a device or a partition of an
image file, such as `disk.img2`. The extent of a partition is its start and its size in sectors
from the same output.

A layout is written as a script of `sfdisk` on its standard input, with
`sfdisk --quiet --wipe never --wipe-partitions never`: a header with the label, `gpt` or `dos` for
the designation `mbr`, the identifier of the table as its `label-id`, the unit `sectors` and the
size of a sector, then a line for every slot in the order of the layout with its `start`, its
`size` and its `type`. A table that stores identities adds the `uuid` and the `name` of every
partition, in quotes where the name contains anything but letters, digits, `_`, `-` and `.`. An
extension is a line with its type alone, and the logical partitions follow it. The program never
erases a signature, since erasing is the job of the port `signature_eraser`.

Every program that ends with an error yields an error with its invocation, its status and its
standard error.

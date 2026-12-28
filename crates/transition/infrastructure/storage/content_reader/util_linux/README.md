# transition_infrastructure_storage_content_reader_util_linux

The adapter of the port `content_reader` that reads what a device contains with the programs of
util-linux. The signature of a device comes from `blkid --probe --output export`: the tag `TYPE`
is its format, and without it the tag `PTTYPE`, where `dos` becomes `mbr` so that it matches the
designation of a scheme. The status 2 of `blkid`, and an output with nothing but the tags
`PART_ENTRY_*` of the partition table around the device, are the absence of a signature.

The contents of a disk come from
`lsblk --json --bytes --output PATH,SIZE,FSTYPE,LABEL,PTTYPE`: a content for the disk and one for
every device below it, in the order of the tree, each with its path, its size, its label and its
format. The format is the file system, and for the disk itself its partition table, again with
`dos` as `mbr`. A partition takes no format from the table it belongs to, since `lsblk` reports
the table of the disk for every partition.

Every program that ends with an error yields an error with its invocation, its status and its
standard error.

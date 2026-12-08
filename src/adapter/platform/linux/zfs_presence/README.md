# ZFS presence

The functions of shell that every program of ZFS of the platform shares to learn whether a pool or
a dataset exists: `pool_presence <pool>` through `zpool list` and `dataset_presence <dataset>`,
for a dataset or a snapshot, through `zfs list`. Each returns 0 where it exists and 1 where ZFS
reports it absent, such as a pool an install has yet to create, without a word, so an install
reports what it creates and nothing it merely looked for, and ends its program with the report of
ZFS on any other failure.

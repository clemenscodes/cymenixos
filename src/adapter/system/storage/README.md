# Storage

The port `system.storage`, an `Option` of the machine: its storage, with the setting `root`, the
root of the machine by the names of its pool and of its partition, and the name of a volume where
the root is the file system of a volume of the subpool of that partition. The root is stated here
once and never found by a mount point: the file system it names is the root, and its interface
states the root to every port that depends on it. It reads the interfaces of its pools and of
their subpools, so a root that names a pool, a partition or a volume the machine lacks is an
error at that field of the root, and a change of the root needs an installation.

Below it are its pools, entire disks with their partition table, the partitions of every pool
with their file systems or their subpools, the disks that a machine writes from its pools, the
unlocking of every encrypted partition, the swap, the persistence of the state of the machine,
and the file systems a host shares with the machine.

# transition_core_storage_disk

A disk as the layout sees it: its capacity in bytes and the size of its sectors, which is 512 or
4096 bytes and nothing else. An extent is a run of sectors on the disk, its start and its count of
sectors, and it ends at the sector after its last one.

# transition_adapter_storage_disk_finder_device_directory

The adapter of the port `disk_finder` that finds disks and partitions through the directories of
the devices the kernel and udev fill. A disk is the link in `/dev/disk/by-id` whose name ends in
`_<serial>` or `-<serial>`, or in `_<serial>_<namespace>` where the declaration names a namespace,
and that is no partition, so its name does not end in `-part` and a number. A link of a disk on
USB ends in the instance of its unit after the serial, such as
`usb-SanDisk_Cruzer_4C530001234-0:0`, and the adapter compares the name without that instance. The
adapter follows
the link to its device, waits up to 15 seconds in steps of 250 milliseconds while no link matches,
and refuses a serial whose links lead to two different devices.

A partition is the entry below `/sys/class/block/<disk>` whose file `partition` states its number.
Reading whether it is present answers at once, while finding it waits up to 15 seconds until both
the entry and its node in `/dev` exist and then returns that node. Whether a device is present is
whether its path exists, and the sector count of a device is the file `size` of its entry in
`/sys/class/block`, counted in sectors of 512 bytes, once a link such as `/dev/mapper/vault` is
followed to its name such as `dm-0`.

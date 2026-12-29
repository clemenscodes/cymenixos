# Absent disk

Installs a machine of five disks and starts it as the machine check does, then takes disks away and
attaches them again. The root is on an encrypted mirror of ZFS across the disks `first` and
`second`, the files of the bootloader on `start`. The disk `data` has an encrypted pool of ZFS, which
the initramfs mounts at `/mnt/data`, and the disk `archive` a file system of ext4, which the
activation mounts at `/mnt/archive`. A service names each of these two mount points.

| Disk taken away | The start |
|---|---|
| `second`, then `first` | prints the absent copy, opens the other one and starts from it |
| `data` and `archive` together | prints both absent pools, covers both mount points against every write, starts neither of the two services and leaves both down |
| `first` and `second` together | cannot find the root, prints that every copy is absent and opens the rescue shell on the console, which answers a command typed there |

After each absence a start with every disk passes every probe. The probe `data-probe` runs in every
start that reaches the system: the records of both disks are unchanged, the root contains nothing below their mount points,
and `/dev/step_omissions` names what is absent, and does not exist where nothing is. In a start
without a disk, the service `data_report` runs that probe and reports its success, since the other
probes of the machine wait five minutes each for what is absent.

`passphrase.age` is the passphrase of the test, which the machine check replaces by one of its own.

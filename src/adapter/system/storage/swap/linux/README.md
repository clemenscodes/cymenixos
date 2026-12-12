# Linux

The adapter `linux` of the port `system.storage.swap`: the swap of the kernel Linux, which `swapon`
turns on once while the machine starts.

With the resumption `attempt`, the activation computes where the swap file begins on its device
before it activates the generation: `findmnt` names the identifier of its file system, never the
name the kernel gave its device, and the offset
is the one of `btrfs inspect-internal map-swapfile` on btrfs, or the first extent that `filefrag`
states on every other file system. A file system without an identifier or a file without an
extent is an error of the activation, and a file that does not exist yet records nothing. It
writes both to `/var/lib/swap/resumption`, which the bootloader hands to the initramfs as the early
file `/swap/resumption` at every start. In the initramfs, a resumption step writes the offset to
`/sys/power/resume_offset` and the device of the identifier to `/sys/power/resume`, once every
block device is present and before any file system is mounted, so the kernel resumes a hibernation
that the swap contains, and otherwise the start goes on and the kernel keeps the device for the
next hibernation. `blkid` finds that device by the identifier itself, never through a link of
`/dev/disk/by-uuid`, since the rules of the device manager link no device of the device mapper
there that they did not create themselves, such as a root on LVM or LUKS that the initramfs
unlocked; a location whose identifier names no device is an error of the step. Where the file is
absent, as at a start before any location was recorded, the step does nothing.

The start of the system never writes `/sys/power/resume`, since the kernel resumes a hibernation
as soon as that file names a device, and once the file systems are mounted for writing, an image
restored then would replace the memory of a system whose disks already changed under it. Without a
device from the initramfs, the kernel writes a hibernation into the first swap that is on.

Where the file states its `size`, every start creates the swap file before it turns it on, if it
is absent: `btrfs filesystem mkswapfile` on btrfs, and `fallocate`, the mode 0600 and `mkswap` on
every other file system. A file that exists keeps its size.

Where the file states its `size` or the resumption `attempt`, its interface states its
`installation`: `swap-probe` finds the file below the root it receives and, with the resumption,
the record of its location there, and `swap-creation` creates the file as every start does and
records its location below that root, so the archive of early files that the installation writes
already names the swap and the first hibernation after the installation resumes.

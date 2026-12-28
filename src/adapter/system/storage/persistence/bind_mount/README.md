# Bind mount

The adapter `bind_mount` of the port `system.storage.persistence`. It offers its realization in
the channels `early` and `root` of the interface linux: the invocations of the phase
`persistence` of the initramfs that bind every persisted path, and the invocations of the phase
`start` of the activation that give every user its retained paths. The mount point of its location
is the mount point of the file system it names, or of its subvolume, and a location that reaches no
mounted file system is an error. A location names a volume at any depth below its partition by the
innermost name of the volume, as the root of the storage does, and a name that several volumes
below the partition share is an error at `location.volume`. For every persisted directory, the initramfs creates the
directory with its mode below that mount point and mounts it at its path in the root, in the phase
`persistence`, which follows the mount of the root and of every file system below it, so the
activation already finds the state of the machine
present. A location on a file system whose `mount_stage` is `start`, such as an ext4 or a vfat beside
the root, which the activation mounts after the initramfs, is therefore an error at
`location`, while the root and every file system the initramfs mounts, such as btrfs and ZFS,
serve as its location. For every persisted file, it creates the directory of the file with its mode below that
mount point, the file itself on both sides where it is missing, without touching its content, and
mounts the retained file over the file in the root. A directory or a file below another persisted
directory is mounted after it, the shallower path first, so the outer mount never hides the inner
one.

Every directory above a persisted path in the root, such as `/home/clemens` and `~/.config` above
`~/.config/qBittorrent`, receives the owner and the mode of the same directory below the mount
point, so an account owns its home and every directory of it that
contains no mount of its own.

The paths of a home come from the `persistence` of the homes that the roles of every flavor and
every user offer in the channel `home`, each path below the home that `account_home` of the
platform names for its user, which `account_homes` of the platform finds by the entry `user` of
the offer. A path
that a user persists in several flavors is retained once, and every flavor mounts the paths of every
user, so a boot into another flavor hides nothing a user retains. The initramfs creates the home of
every user that persists a path below the mount point with the mode 0700, then every directory of
that home it retains and the directory of every file it retains with the mode 0700, so no other account
reads what a user retains. Once the activation has realized the accounts, an invocation of the phase
`start` for every user gives the user its home, every directory between the home
and a retained path, and every retained path, in the root and below the mount point, through `chown` with
the name of the user and its own group, and so it gives every directory of the settings whose
`owner` is that user to it, with its ancestors below the home, also where no role of the user
persists a path. The identifier of an account is only known once the
activation has allocated it, so the initramfs cannot set it, and from the next boot on the
directories in the root take that owner from the mount point.

Its `installation` states `persistence-probe` and `persistence-creation`, which find and create,
below the root they receive, every directory of its settings and of the offers of the channel
`persistence` on the mount point of its location with its mode, and the directory of every file
with its mode, and `persistence-mount`, which binds every persisted directory of the settings, the
offers and the homes from its location below the root onto its path below the root, the outer
before the inner, and then every persisted file, created empty on both sides where it is missing,
as the initramfs does at every start, so whatever an installation writes there, such as the copy
of a repository, the packages below `/usr/lib` or `/var/lib/cymenixos/packages.json`, lands in the
location and outlasts a root that resets.
The paths of a home follow at the first start, once the activation knows their owners.

Several flavors of one machine, or several roles of one flavor, may offer the same persisted
directory or file, such as `/var/lib/NetworkManager` of the network of every flavor, while the
initramfs of the machine binds each path once. The adapter therefore retains one of several equal
declarations, and refuses declarations of one path that differ, such as in their mode, with an error
when the machine is evaluated, so no initramfs ever binds one path twice and stops the start.

It reads the values the selected adapters offer in the channel `persistence` of the interface
`linux`, and the homes of the channel `home`.

Where it persists a directory, it offers in the channel `probes` of the interface `linux` the probe
`persistence`, the program `persistence-probe`, which finds every persisted directory and its
location present.

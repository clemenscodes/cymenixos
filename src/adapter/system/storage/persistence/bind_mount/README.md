# Bind mount

The adapter `bind_mount` of the port `system.storage.persistence`. The mount point of its location
is the mount point of the file system it names, or of its subvolume, and a location that reaches no
mounted file system is an error. A location names a volume at any depth below its partition by the
innermost name of the volume, as the root of the storage does, and a name that several volumes
below the partition share is an error at `location.volume`. For every persisted directory, the initramfs creates the
directory with its mode below that mount point and mounts it at its path in the root, once the root
and that file system are mounted, so the activation already finds the state of the machine in
place. A location on a file system whose `mount_plan` is `start`, such as an ext4 or a vfat beside
the root, which a step of the start mounts after the initramfs, is therefore an error at
`location`, while the root and every file system the initramfs mounts, such as btrfs and ZFS,
serve as its location. For every persisted file, it creates the directory of the file with its mode below that
mount point, the file itself on both sides where it is missing, without touching its content, and
mounts the kept file over the file in the root. A directory or a file below another persisted
directory is mounted after it, so the outer mount never hides the inner one.

Every directory above a persisted path in the root, such as `/home/clemens` and `~/.config` above
`~/.config/qBittorrent`, receives the owner and the mode of the same directory below the mount
point, so an account owns its home and every directory of it that
contains no mount of its own.

The paths of a home come from the persistence of the homes the port reads, every flavor and every
user, each path below the home that `account_home` of the platform names for its user, the second
name of the key the port reads them under, after the flavor and before the entry of a role, such
as the browser `brave` of `desktop.clemens.brave`. A path
that a user persists in several flavors is kept once, and every flavor mounts the paths of every
user, so a boot into another flavor hides nothing a user keeps. The initramfs creates the home of
every user that persists a path below the mount point with the mode 0700, then every directory of
that home it keeps and the directory of every file it keeps with the mode 0700, so no other account
reads what a user keeps. Once the activation has realized the accounts, the step
`persistence owner <user>` of the start gives the user its home, every directory between the home
and a kept path, and every kept path, in the root and below the mount point, through `chown` with
the name of the user and its own group, and so it gives every directory of the settings whose
`owner` is that user to it, with its ancestors below the home, also where no role of the user
persists a path. The identifier of an account is only known once the
activation has allocated it, so the initramfs cannot set it, and from the next boot on the
directories in the root take that owner from the mount point.

Its `installation` states `persistence-probe` and `persistence-creation`, which find and create,
below the root they receive, every directory of its settings and of the contributions it receives
on the mount point of its location with its mode, and the directory of every file with its mode,
and `persistence-mount`, which binds every persisted directory of the settings, the contributions
and the homes from its location below the root onto its path below the root, the outer before the
inner, as the initramfs does at every start, so whatever an installation writes there, such as the
copy of a repository, lands in the location and outlasts a root that resets.
The paths of a home follow at the first start, once the activation knows their owners.

Several flavors of one machine, or several roles of one flavor, may contribute the same persisted
directory or file, such as `/var/lib/NetworkManager` of the network of every flavor, while the
initramfs of the machine binds each path once. The adapter therefore keeps one of several equal
declarations, and refuses declarations of one path that differ, such as in their mode, with an error
when the machine is evaluated, so no plan of an initramfs ever names one step twice and stops the
start.

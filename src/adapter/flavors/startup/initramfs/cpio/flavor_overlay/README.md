# Flavor overlay

The program `flavor-overlay` of the initial file system in RAM, which runs once the root and every
file system and persisted path below it are mounted at `/sysroot`. It reads the parameter
`cymenixos.tree` of the kernel, which the boot entry of a flavor names where its tree exists:
`/usr/lib/<digest>-<flavor>`, which an installation or a switch writes, as
`docs/plans/FLAVOR_TREES.md` describes.

Where the parameter names a tree, `/usr/lib` is a mount of its own, such as the persisted packages
of an impermanent machine, and the tree exists below the root, it binds the disk of the root to
`/var/lib/cymenixos/overlay/disk` and mounts an overlay at `/mnt/flavor` with the tree as its lower
layer, `/var/lib/cymenixos/overlay/mutations` of that disk as its upper layer and
`/var/lib/cymenixos/overlay/work` beside it, named through the binding, so the overlay names its
upper layer by a path that names the same directory on the started root. It mounts a second
overlay at `/usr/lib` of the first one, with `/usr/lib` of the tree as its lower layer, the
directory of the packages on their file system as its upper layer and
`/var/lib/cymenixos/overlay/packages/work` of that file system as its work, so `/usr/lib` shows the
libraries, modules and drivers of the tree beside every package, and a switch writes new packages
onto their file system. The lower layer comes through the first overlay, a file system of its own,
since overlayfs refuses a layer within another layer of one file system, and the tree is a directory
of the packages. The program then moves every other mount
below `/sysroot` onto the same path of the overlay, a persisted file onto a file and every other
mount onto a directory. It reads the paths of the mounts from the raw output of `findmnt`, which
writes a space, a backslash and every character beyond ASCII as `\x` with its code, and decodes each
before it uses it, so a mount such as `.config/Mullvad VPN` moves as well. It moves the binding of
the disk onto `/var/lib/cymenixos/overlay/disk` of the overlay, where the disk of the root stays to
see, unmounts `/sysroot` and moves the overlay to `/sysroot`, so `switch_root` leaves no mount
behind and starts the flavor on its tree, and writes the path of the tree to
`/var/lib/cymenixos/tree` of the overlay, which tells the activation that this start runs on that
tree. A write reaches the upper layer, which the next
boot of an impermanent machine empties, and the tree and the packages stay as they are. Without
the parameter, where the packages are on the root itself, where the tree is absent, or where the packages fill
a file system of their own, which leaves no location for the work of their overlay, the root
stays as it is, the program removes `/var/lib/cymenixos/tree` and reports why, since overlayfs refuses layers within each other on
one file system.

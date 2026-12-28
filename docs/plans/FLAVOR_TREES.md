# Flavor trees

A working note, not a decision. The owner stated on 2026-12-15 that every flavor is a complete
file system of its own, mounted as one overlay at its boot, that a flavor is chosen at boot alone,
never at run time, since flavors may start other kernels, that the tree of a flavor is buildable
and inspectable before any boot, that the deploy and the switch make it a part of the hierarchy
with the right owners and modes, and that a boot only empties the root and mounts the overlay
again, so drift is controlled at the switch and undone by every boot. Mutations are allowed and
never persistent; a change worth retaining is declared.

A minimal flavor contains a narrow `/usr`, one account below `/home` and little else; a flavor for
games contains everything games need. Both start equally fast, since their trees were written before.

## The tree at build time

The generation contains, for every flavor, `flavors/<flavor>/tree`, a derivation named after the
flavor: every path the flavor writes, a directory as a directory, every file and every link as a
link into the store, every mirror as a directory with a link to every entry of its source. A
person inspects it with `nix build`. The modes, the owners of the homes and the capabilities stay
in `configuration.json` beside it, since the store retains neither.

## The pool

Every package is once in `/usr/lib/<digest>-<name>`, addressed by its content. `cymenixos
hierarchy` writes every package of the closure of the machine generation, which contains every
tree, so the pool knows no flavor.

## The tree in the hierarchy

The tree is a package of the closure, so it is written like one, at `/usr/lib/<digest>-<flavor>`,
with one difference: a link of a tree whose chain ends at a file of the pool becomes a hard link to
that file, a real file that costs no space, shared by every flavor and every generation. A tree
that did not change retains its digest and its location.

The deploy, `cymenixos install` through `cymenixos hierarchy` inside the new root, and the switch
then set the rights of every tree as root: a file whose mode differs from 0644 and 0755 or that
has capabilities becomes a real copy with its mode and its capabilities, a directory receives its
mode, and every path below a home is written with the rights of its account, whose identifier the
same step allocates. The writer of a disk image runs `cymenixos hierarchy --contents` in the
sandbox of its build, which copies alone, since that sandbox sets neither owners nor setuid.

## The boot

Every boot entry whose tree exists names it as `cymenixos.tree=/usr/lib/<digest>-<flavor>`. The
initial file system in RAM mounts `/` as one overlay: its lower layer is that tree, its upper layer
`/var/lib/cymenixos/overlay/mutations` of the disk of the root, which an impermanent machine rolls
back to empty. Every mount below the root, the pool on `/usr/lib` and the persisted paths among
them, moves onto the overlay. Where the pool is on the root itself, the root stays as it is, since
overlayfs refuses layers within each other on one file system. A write reaches the upper layer by
copy up, so the tree and the pool stay as they are. A boot mounts exactly one overlay with exactly
one lower layer, whatever the number of flavors.

## The switch

A switch never changes the flavor that runs. It writes the tree of every flavor and its rights, and
it writes the changes of the running flavor into `/` as now, which reaches the upper layer; the
next boot takes the new tree as its lower layer.

## The start

The initial file system in RAM writes the path of the tree it mounted to `/var/lib/cymenixos/tree`
of the overlay, and removes that file where it mounts none. A start whose file names the tree of
its own flavor writes no entry: it realizes the accounts and marks its generation, since the tree
already contains every entry with its rights. Every other start writes the entries as before. A
start retains the packages of its flavor and the tree of every flavor of its machine generation and
removes every other location, the trees of generations no longer retained among them.

## Still open

- The proof in QEMU through `deploy_rehearsal`, whose machine has the storage of oro.

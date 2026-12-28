# Tests

The cases of the configuration constructors: `machine` is a machine of files, from the root through
the flavors with their settings and their entries, a flavor and a scope, each naming its children
by their paths, to the settings of the kernel; `mismatch` is the same machine whose file at the
location of the kernel states the settings of the initramfs; and `omission` is the machine whose init
states `inclusion = false`, which the resolution leaves out; and `base_entry` is a machine whose flavor
`rescue` builds on the flavor `console` with a kernel of its own and without its init. Inline roots
show a chain of base entries, a base entry that names no entry or one left out, and a cycle. A root stated inline with a plain set
instead of the flavors shows a child that no constructor made.

The fixture of the concept recursion, a small tree of storage whose volumes name their subpool
again, shows a root stated inline whose volume states its subpool with the constructor of the
subpool, and one that states it with the constructor of the volumes.

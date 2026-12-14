# Family

A family is the declaration of what several adapters share, such as the menu of GRUB that every
adapter of GRUB writes or the declarations of the file systems that the adapters of a partition
and of a volume implement. `family` takes its parts, a set of any values, and marks them, so its
directory lives in the tree beside the adapters that read it, below their port or a scope, and
never in the platform. The walk of the tree never enters a family, a family is neither a node nor
an adapter, and the tree offers every family by the directory of its path in `families`, where an
adapter reads it, such as `cymenixos.tree.families."system/startup/bootloader/grub"`.

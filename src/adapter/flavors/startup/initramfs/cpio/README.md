# Cpio

The adapter `cpio` of the port `flavors.(flavor).startup.initramfs`: an archive of cpio,
compressed with zstd, whose `/init` is a program of invocations of the platform, behind every
prepended archive
a provider of the channel `early` names, which the image retains uncompressed at its start, as the kernel expects for
the update of the microcode. Its own invocations create the mount points, mount `devtmpfs`, `proc` and
`sysfs`, and load `overlay` and every module its setting `modules` or a provider name in `modules.start`, once,
from the closure of the modules of the kernel. That closure contains, from the packages of `firmware` a
provider names, every file of firmware a module of the image names, which `firmware_directory`
beside it copies and the image retains at
`/lib/firmware`, where the kernel looks for it, so a driver of the initramfs finds its firmware as
the driver of the machine does, and nothing else of those packages enters the image. It knows no device manager: the device manager of the
flavor offers its invocations in `phases.devices`, such as the daemon of eudev with its rules, the
trigger of an event for every device and the wait until every event is settled, and its last
invocation in `phases.completion`, such as the end of its daemon, so the device manager of the machine starts
anew. The device manager loads every module of `modules.demand` from `/lib/modules` as its
hardware appears, and creates the links below `/dev/disk` that name a device by its label, its
partition label or its identifier. The image contains `modprobe` of kmod at `/sbin/modprobe`, where the kernel looks
for it, so the kernel loads every module of `modules.demand` it requests by its name itself, such
as a cipher that an encrypted volume needs, the cipher that a key of `encrypted-keys` needs, or
the language of a file system.

The program runs its invocations in this order, every phase in the order of its list: its own
mounts, the modules, `phases.console`, such as the layout of the keyboard, `phases.devices`, the
work of `phases.block_device`, `phases.resumption`, `phases.root`, which mounts the root,
`phases.mounts`, which mount the file systems below it, `phases.persistence`, which bind the
durable state onto them, the work and the mounts of every pool the machine can start without, each
pool in a program of its own whose error ends no start, as `absent_pools` of the platform states,
the creation of `dev`, `proc`, `sys` and `run` below `/sysroot`, since
`switch_root` moves its mounts there and a root that every start renews begins empty,
`flavor-overlay`, which mounts the tree of the flavor that starts as the root where the packages
are a mount of their own, as `flavor_overlay/README.md` states, and `phases.completion`. It orders the work of `phases.block_device` by its location: the work of a location
with fewer names comes first, and at one location the `presence` of a device before its `opening`
and its opening before the `assembly` of what it contains, each in the order it arrives, so a
volume group on an encrypted partition is assembled after the unlock, and an encrypted volume of
that group is unlocked after the assembly. The image contains the program of every invocation
and every offered content. Once every invocation has succeeded, `switch_root` moves to
`/sysroot` and starts the program the kernel parameter `init` names. When an invocation fails,
the image follows the setting `rescue` of its port: it contains the rescue shell of the platform
and opens it on the console where that setting is `shell`, and where it states none its program ends, which
ends the first process of the machine.

It reads the early work that the selected adapters offer in the channel `early` of the interface
`linux`, and the tree of the modules of the kernel of its flavor from the channel `kernel`, and
offers the directory of the modules of its image in the channel `initramfs`, which the platform
retains as `initramfs_modules` in the generation. Its
setting `modules` states the modules of Linux of the image: `modules.start`, those it loads at its
start, and `modules.demand`, those it contains for a later request, none by default.

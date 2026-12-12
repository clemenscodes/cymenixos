# Cpio

The adapter `cpio` of the port `flavors.(flavor).startup.initramfs`: an archive of cpio,
compressed with zstd, whose `/init` is a plan the executor follows, behind every prepended archive
a contributor names, which the image keeps uncompressed at its start, as the kernel expects for
the update of the microcode. Its own steps create the mount points, mount `devtmpfs`, `proc` and
`sysfs`, and load every module the settings or a contributor name in `modules.start`, once, from
the closure of the modules of the kernel. That closure contains, from the packages of `firmware` a
contributor names, every file of firmware a module of the image names, which the image keeps at
`/lib/firmware`, where the kernel looks for it, so a driver of the initramfs finds its firmware as
the driver of the machine does, and nothing else of those packages enters the image. It knows no device manager: the device manager of the
flavor contributes its steps to `steps.devices`, such as the daemon of eudev with its rules, the
trigger of an event for every device and the wait until every event is settled, and its last step
to `steps.completion`, such as the end of its daemon, so the device manager of the machine starts
anew. The device manager loads every module of `modules.demand` from `/lib/modules` as its
hardware appears, and creates the links below `/dev/disk` that name a device by its label, its
partition label or its identifier. The image contains `modprobe` of kmod at `/sbin/modprobe`, where the kernel looks
for it, so the kernel loads every module of `modules.demand` it requests by its name itself, such
as a cipher that an encrypted volume needs, the cipher that a key of `encrypted-keys` needs, or
the language of a file system.

The steps end in five markers: `modules` follows every module, `console` follows `devices` and
every step of `steps.console`, such as the layout of the keyboard, `device_preparation` follows
`modules` and every step of `steps.devices`, `block_devices` follows `device_preparation` and every
step of `steps.block_device`, and `resumption` follows `block_devices` and every step of
`steps.resumption`. A contributed step,
such as a step of `steps.root` that mounts the root, follows the markers and the steps it needs,
and the image contains the program of every step and every contributed content. Every step of
`steps.completion` follows every other step. Before them, the step `root_mount_points` creates
`dev`, `proc`, `sys` and `run` below `/mnt-root` once every step of the root has mounted it, since
`switch_root` moves its mounts there and a root that every start renews begins empty. Once every
step has
succeeded, `switch_root` moves to `/mnt-root` and starts the program the kernel parameter `init`
names. When a step fails, the image follows the setting `rescue` of its port: it contains the
rescue shell of the platform and opens it on the console where that setting is `shell`, and
otherwise its plan ends, which ends the first process of the machine.

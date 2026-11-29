# Cpio

The adapter `cpio` of the port `startup.initramfs`: an archive of cpio, compressed with zstd, whose
`/init` is a plan the executor follows. Its own steps create the mount points, mount `devtmpfs`,
`proc` and `sysfs`, load every module a contributor names from the closure of the modules of the
kernel, and end in the step `modules`. A contributed step follows the steps `devices`,
`processes`, `system` and `modules` it needs. Once every step has succeeded, `switch_root` moves to
`/mnt-root` and starts the program the kernel parameter `init` names; when a step fails, a shell
opens on the console.

# The shutdown of runit

The invocations of stage 3 of runit, which runs once stage 2 has ended and runsvdir has stopped every
service. It first ends every process that is no service, such as a session over SSH or a program a
account left running, with `killall5` of busybox, which spares the session of the stage itself: the
signal TERM, then the `termination_delay` it receives, the `shutdown.termination.delay` of the
init in seconds, then the signal KILL, since such a process retains the file systems busy. It then
turns off every swap and syncs the disks, then unmounts every file system it can, remounts the
others read only and remounts the root read only, so the machine halts or reboots with clean file
systems even where an unmount fails.

The release leaves the file systems of the kernel alone, `proc`, `sysfs`, `devtmpfs` and
`devpts`, which contain no data, as `umount --all` does without a list of types: the protection of the
root reads `/proc/mounts` through `findmnt` after the release, so a release that unmounted `/proc`
left the root writable at the power off and its journal to replay at the next start.

Both leave every overlay alone, the root among them: an overlay retains no data of its own, its
upper layer is a file system of its own that the release unmounts or remounts read only, and the
kernel refuses to remount an overlay read only while its layers are in use, such as the root of a
system in memory, whose upper layer is a tmpfs.

Its last invocation starts the kernel that kexec loaded, where one is loaded, with
`kexec --exec` once every file system is released, after it mounts sysfs again where it is missing, to read whether a kernel is loaded, so a deployment that loads the system in memory
on a machine without EFI variables restarts into it through the same stop of the services and
release of the file systems as every reboot, instead of a kexec beside a running system. Where no
kernel is loaded, the invocation does nothing and runit restarts or halts the machine.

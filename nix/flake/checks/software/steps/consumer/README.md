# Consumer

The last step of the check `software`: the generation of a machine as the repository of a machine states it: a port and an adapter of its own
in its own `src`, `flavors.(flavor).banner` with the adapter `console`, written in the same form as
every port and adapter of CymenixOS, and its configuration in the files of `machine`, one directory
for every port, each file naming its constructor, the banner as
`cymenixos.settings.flavors.banner` like every port of CymenixOS. `load` resolves the files and
assembles the machine with the tree of `src` merged into the tree of CymenixOS through its
`extensions`. The step of the banner runs while the machine activates, as the first process, so its
output reaches the log of the kernel as one record at the level info under the name of its program,
`busybox: consumer banner in place`, and the machine boots without `quiet`, so the console shows
that log. The step fails unless the console states that record within 20 seconds from the start of
QEMU.

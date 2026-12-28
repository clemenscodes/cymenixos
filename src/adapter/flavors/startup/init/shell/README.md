# Shell

The adapter `shell` of the port `flavors.(flavor).startup.init`: the least init that makes a
system an account can reach. Its program, process one, mounts `/proc`, `/sys` and `/dev` where they
are not mounted yet, writes `cymenixos: the shell of the console` to the console and runs the shell
of busybox on the console, again whenever it ends, so the machine never loses its process one. It
offers nothing in any channel. It depends on the userland of its flavor, reads its channel `userland` and composes the root of
its flavor as every init does, through `root_composition.root` of the platform from the values
offered in the channel `root`, as runit does: the kernel of every flavor offers its modules there,
and only the tools of a userland location and run them.

It supervises no service and runs no invocation: an offer of either in the channel `services` is
an error of the evaluation, since what nothing runs would fail without a word. It states no
program that restarts into a loaded kernel, so a deployment starts that kernel itself.

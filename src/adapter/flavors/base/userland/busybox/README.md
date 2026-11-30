# BusyBox

The adapter `busybox` of the port `flavors.(flavor).base.userland`: the userland of one BusyBox. Its
shell at `/bin/sh` is the shell of BusyBox, which is the shell of the rescue as well and the one
login shell it names, and its refusal is `nologin` of BusyBox. Its one package is BusyBox, so every
applet of it appears below `/usr/bin`, and it makes no program privileged. Its commands are the
applets `mount`, with the short option `-t tmpfs` for a file system in memory, `mkdir` with `-p`,
and `true`, since the applets of BusyBox have no long options.

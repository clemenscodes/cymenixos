# BusyBox

The adapter `busybox` of the port `flavors.(flavor).base.userland`: the userland of one BusyBox. Its
shell at `/bin/sh` is the shell of BusyBox, which is the shell of the rescue as well and the one
login shell it names, and its refusal is `nologin` of BusyBox. Its packages are BusyBox, so every
applet of it appears below `/usr/bin`, and the `programs` of its settings, its configuration files
are the `configuration_files` of its settings, and it makes no program privileged. Its commands are the
applets `mount`, with the short option `-t tmpfs` for a file system in memory, and `mkdir` with
`-p`, since the applets of BusyBox have no long options.

It supports the interface `linux` of the kernel and offers its shell, its packages, its privileged
programs, the `configuration_files` of its settings and its commands in the channel `userland` of
the interface `linux`, which the init, the display manager and the account database read. Its
setting `configuration_files`, none by default, states the files a machine places below `/etc` of
the flavor itself.

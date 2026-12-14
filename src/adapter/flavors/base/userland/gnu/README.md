# GNU

The adapter `gnu` of the port `flavors.(flavor).base.userland`: the userland of a distribution of
the FHS, as Debian and Arch have it, so a script that starts with `#!/bin/bash` runs as on Debian.
Its shell at `/bin/sh` is bash, which is the shell of the rescue as well, its login shells are
`/bin/sh`, `/bin/bash` and `/usr/bin/bash`, and its refusal is `nologin` of shadow. Its packages
are bash, coreutils, util-linux, procps, sed, grep, findutils, shadow and kmod, and the rest of the
base every shell script expects, as NixOS installs it on every machine: awk, diff and patch, tar,
cpio, gzip, bzip2, xz and zstd, less, which, time, the tools of ACLs, of extended attributes and
of capabilities, the tools of ncurses such as `clear` and `tput`, `getconf` and `getent`. It makes `mount`
and `umount` of util-linux and `su`, `newgrp` and `sg` of shadow privileged with setuid, and
`newuidmap` and `newgidmap` of shadow with the capabilities `cap_setuid+ep` and `cap_setgid+ep`,
all at `/usr/bin`. Its commands are `mount` of util-linux with `--types tmpfs` for a file system
in memory, and `mkdir` with `--parents` of coreutils. The `programs` of its settings join its
packages, and its configuration files are the `configuration_files` of its settings.

It supports the interface `linux` of the kernel and offers its shell, its packages, its privileged
programs, the `configuration_files` of its settings and its commands in the channel `userland` of
the interface `linux`, which the init, the display manager and the account database read. Its
setting `configuration_files`, none by default, states the files a machine places below `/etc` of
the flavor itself.

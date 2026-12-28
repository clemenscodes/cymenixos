# Userland

The port `flavors.(flavor).base.userland`: the shell and the basic tools of a flavor. Its setting
is the `programs` without configuration a machine adds to the flavor. The port has no interface:
the shell, the tools and where they live are knowledge of a system. On Linux, every adapter offers
them in the channel `userland` of the interface `linux`, whose structure
`cymenixos.linux.structures.channels.userland` states five things, and the init of the flavor,
which composes its root, the display manager and the account database read them there, so they
name no tool of their own. Each adapter states the `configuration_files` a machine writes itself
below `/etc` of the flavor in its own settings.

- `shell`: its `program`, which `/bin/sh` names and which the activation starts as its rescue,
  its `login`, with its `default_path`, the path of the Filesystem Hierarchy Standard of the login
  shell of an account that states none, root among them, `/bin/bash` for `gnu` and `/bin/sh` for
  `busybox`, and its `paths`, the paths of its login shells, which `/etc/shells` names beside the
  shell of every account, and its `refusal`, `/usr/bin/nologin`, the shell of an account that
  never logs in, such as the account of a service, so `/etc/passwd` names no path of the store.
- `packages`: the packages of the basic tools and the `programs` of its settings, whose programs,
  libraries and data the root of the flavor locations below `/usr`.
- `privileged_programs`: the basic tools that run with rights beyond those of their caller, each
  with its path, its source, its mode and its capabilities.
- `configuration_files`: the `configuration_files` of the settings of its adapter, which the root
  of the flavor locations below `/etc`.
- `commands`: what the activation of the flavor runs before its root is present, each an
  invocation to which its caller appends its operands: `memory_mount` mounts a file system in
  memory at the mount point it receives, and `directory_creation` creates the directory it
  receives with its parents.

Two adapters fill the port, and a flavor selects one. `busybox` is one BusyBox, the userland of a
small machine. `gnu` is the userland of a distribution of the FHS,
bash with coreutils, util-linux and the tools beside them, and every flavor that runs a script of
`#!/bin/bash` selects it. One adapter could not serve both: BusyBox
brings no bash, and its applets refuse the long options of GNU, such as `grep --quiet`, so a
userland of BusyBox breaks the decision of the owner that a script that starts with `#!/bin/bash`
runs as on Debian; and an adapter named `busybox` that brought coreutils and bash would be named
for a tool it is not.

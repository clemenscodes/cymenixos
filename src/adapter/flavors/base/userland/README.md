# Userland

The port `flavors.(flavor).base.userland`: the shell at `/bin/sh` and the basic tools of a flavor.
The hierarchy of the flavor takes them from this port and names no tool of its own. Its interface
states four things.

- `shell`: its `program`, which `/bin/sh` names and which the activation starts as its rescue,
  its `login`, with its `default_path`, the path of the Filesystem Hierarchy Standard of the login
  shell of an account that states none, root among them, `/bin/bash` for `gnu` and `/bin/sh` for
  `busybox`, and its `paths`, the paths of its login shells, which `/etc/shells` names beside the
  shell of every account, and its `refusal`, `/usr/bin/nologin`, the shell of an account that
  never logs in, such as the account of a service, so `/etc/passwd` names no path of the store.
- `packages`: the packages of the basic tools, whose programs, libraries and data the hierarchy
  places below `/usr`.
- `privileged_programs`: the basic tools that run with rights beyond those of their caller, each
  with its path, its source, its mode and its capabilities.
- `commands`: what the plans of the flavor run before the hierarchy is in place, each an
  invocation to which its caller appends its operands: `memory_mount` mounts a file system in
  memory at the mount point it receives, `directory_creation` creates the directory it receives
  with its parents, and `marker` does nothing and succeeds, so it marks a point of a plan.

Two adapters fill the port, and a flavor selects one. `busybox` is one BusyBox, the userland of a
small machine, and the gate `boot` starts it. `gnu` is the userland of a distribution of the FHS,
bash with coreutils, util-linux and the tools beside them, and every flavor that runs a script of
`#!/bin/bash` selects it, as the gate `transition` does. One adapter could not serve both: BusyBox
brings no bash, and its applets refuse the long options of GNU, such as `grep --quiet`, so a
userland of BusyBox breaks the decision of the owner that a script that starts with `#!/bin/bash`
runs as on Debian; and an adapter named `busybox` that brought coreutils and bash would be named
for a tool it is not.

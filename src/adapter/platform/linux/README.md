# Linux

The platform Linux. It walks the tree of ports, the roots `system`, `flavors` and `preferences` of
`src/adapter` of CymenixOS and of the `src/adapter` of every consumer in `sources`, and hands every
declaration the core, the tree as `ports`, the packages of nixpkgs with those of `packages` in their
place, the packages patched to the Filesystem Hierarchy Standard, the writer of plans, the
transition program, the families of the crates as `crate_families`, the wrapper of capabilities,
`environment_path`, the path of the file of the variables of the sessions relative to every home,
`.local/state/cymenixos/environment`, which the stack of authentication names to the module that
reads it, and four functions of an account by its name: `account_home`, its home, `/root` for root
and `/home/<name>` for every other; `account_profile`, the profile of its programs in its home,
`.local/state/cymenixos/profile`; `account_environment`, the file of the variables of its sessions
in its home, `.local/state/cymenixos/environment`; and `home_activation`, the plan that places its
home in the generation the machine runs, `/run/cymenixos/generation/homes/<name>/activation`.

It also hands every declaration `platform`, with `structures`, the structures of Linux that extend
the concepts of the core in `structures`, and `session_environment`, the one merge of the variables
of the sessions in `session_environment`, `private_directory`, a directory of a path that only its
owner reads, of the mode `0700`, and `paths`, the fixed paths of the platform:
`paths.graphical_session_program`, `/usr/libexec/cymenixos/graphical-session-services`, the program
that starts the services of the graphical session of an account. Three parts are what several
adapters of one tool share, each a function of the core, the ports where it needs them and the
packages of the adapter that calls it: `grub_menu`, the menu of GRUB that `grub_libreboot` and
`grub_bios` write; `file_system_declarations`, the declarations of `ext4` and `btrfs` that the
adapters of a partition and of a volume implement; and `terminal_login`, the login on a terminal
that `agetty` and `elogind` run. The platform yields `structures`, `session_environment` and these
three parts as well.

`machine` assembles the configuration of a machine, its roots `system` and `flavors` and the
preferences of its users, and yields its errors, or its outcome, the generation of every flavor,
the entries of the generation of every flavor and the manifest of its instances, and the
generation of the machine, which contains `flavors.json`, with the default flavor and every
flavor, and every flavor below `flavors`. The generation of a flavor is its file hierarchy, so a
flavor without a node at `base.hierarchy` is an error at that node, and it contains at
`homes/<name>` the home of every user the preferences bind in that flavor, built by `home` from
what the roles of that user contribute to the port `preferences`. The manifest of a flavor, the file
`manifest.json` of its generation, records every instance of `system`, of that flavor and of the
roles of its users in `instances`, in `grants` every effective grant the authorization of that
flavor states in its interface, with its mechanisms, or none where the flavor has no
authorization, and in `homes` every managed path of the home of every user in that flavor, by the
name of the user, in the format of the entries of a generation. It also yields, for every
flavor, its kernel, its initramfs and its parameters with the init of its activation, the order of
the flavors with the default first, the interface of the bootloader, the pools, the file systems,
`homes`, the home of every user in every flavor, and `manifests`, the manifest of every flavor.
It finds every instance it reads by the value of its port in the tree, never by the text of a key,
and an error of the variables of the sessions of a home is an error of the machine.

`extension` takes the `sources` of a consumer and yields the platform with the tree of CymenixOS
and those sources merged, so a consumer brings ports and adapters of its own, such as the model of
its hardware.

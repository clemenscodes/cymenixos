# Library

The library of the platform Linux, which the flake offers as `lib.<system>` and whose packages it
offers as `legacyPackages.<system>`, beneath the adapter `linux` of the port `system.platform`,
whose parts it imports from the directory of that adapter. It walks the tree of ports through `core.module_system.tree.walk`, the roots `system`, `flavors` and `preferences` of
`src/adapter` of CymenixOS and of the `src/adapter` of every consumer in `sources`, and hands every
declaration the core, the tree as `ports`, the packages of nixpkgs with those of `packages` in their
place, the packages patched to the Filesystem Hierarchy Standard, the writer of programs of
invocations, the transition program, the families of the crates as `crate_families`, the wrapper of capabilities,
and three functions of an account by its name: `account_home`, its home, `/root` for root and
`/home/<name>` for every other; `account_profile`, the profile of its programs in its home,
`.local/state/cymenixos/profile`; and `machine_home`, the generation of its home in the generation
the machine runs, `/run/cymenixos/generation/homes/<name>`, which the activation of the machine
hands to `cymenixos home activate` with the rights of the account.

It also hands every declaration `platform`, with `structures`, the structures of Linux that extend
the concepts of the core in `structures`, and `session_environment`, the one merge of the variables
of the sessions in `session_environment`, `private_directory`, a directory of a path that only its
owner reads, of the mode `0700`, and `paths`, the fixed paths of the platform:
`paths.graphical_session_program`, `/usr/libexec/cymenixos/graphical-session-services`, the program
of the root of a flavor that a graphical session runs once it has started,
`paths.runtime_directory`, `/run/user`, the directory below which every account has its runtime
directory by its identifier, and `paths.home_environment`, `.local/state/cymenixos/home/environment`
below the home of an account, the file of the variables of the sessions of the generation of the
home the account runs now, which the login shell of the account reads, and `paths.home_services`,
`.local/state/cymenixos/home/services`, the services of that generation, which the account
services start for the account, and `paths.secrets`, the `directory` `/run/secrets` where the secrets of the
machine land and the `account_directory` `home` below it where those of every account land, by
its name, which the adapters of the secrets place and offer in their placement, so no consumer reads
these paths. Two parts are what adapters of several ports share. The first,
`boot_menu`, needs no argument: the menu of the first generation that the writers of the disks place beside the boot
files, and the one place of the order of the flavors, of the activation parameter of a flavor and
of the location of a boot file below the mount point of the boot files, which the platform, the
menu of GRUB and the writers of the disks read. The second, `signature_probe`, is a function of
the core and the packages of the adapter that calls it: the program that finds what a device
contains, which the installation of every layer of the storage shares. `load_option`, a
function of the packages, writes a load option of UEFI and its device path, which the menu
of GRUB and `memory_start` share. What only the adapters of one port share is no part of
the platform but a family beside those adapters, such as the menu, the core image and the
installation of GRUB below `system/startup/bootloader/grub`, the layout of a pool and the
identifiers of its disks below `system/storage/pools/layout` and
`system/storage/pools/disk_identifiers`, the writer of an image below
`system/storage/disks/image_writer`, the login on a terminal below
`flavors/session/login/terminal`, the wake of the network interfaces below
`flavors/network/connection/wake`, the declarations of the file
systems below `system/storage/pools/partitions/filesystem/declarations` and the presence
of ZFS below `system/storage/pools/partitions/zfs_presence`, the family of Chromium below
`flavors/applications/browsers/chromium_family` and that of fontconfig below
`flavors/display/fonts/fontconfig_family`, each read through
`cymenixos.tree.families`. `place_devices`, a
function of the core, is what Linux names below the places of the storage: the name of the device
mapper of a place, the device the unlocking opens for it, the label of a file system and the
implementations of the pools, the subpools and the file systems that hand each its device.
`offer_values` yields the values of the offers of a channel, which every reader of a channel takes
through it, and `field_values` joins the values of one field of them. `early_program` is the
program of a tool linked statically and stripped for an image that starts without the store, which
every adapter that hands the unlocker of `linux_unlocker` a program builds. `applications` is what several adapters of the
applications of an account share, each a function of the packages of the adapter that calls it:
`default_variables`, the variable that names the default adapter of a role, such as `EDITOR`, by the
name its caller passes, and `argument_package`, a package whose program starts with the arguments it
receives. `checkout` is the invocation of the activation of a home that copies
a tree of the store to a path of the home as a writable tree of the account, only while nothing
exists at that path, for every role whose configuration an account keeps as a checkout of its own,
such as the flake of the machine and the configuration of an editor. `i686_layout` lays out drivers
of 32 bits as one package of the programs of the root, their libraries below `/usr/lib32` and their vendor
files below `/usr/share` under names of their own, for every adapter of graphics. The platform yields
`structures`, `session_environment`, these
six parts, `applications` and `i686_layout` as well, and `packages`, the packages it hands
every declaration, so that a gate runs a program of the machine, such as Hyprland, from the same
package the machine runs.

`machine` assembles the configuration of a machine, its roots `system` and `flavors` and the
preferences of its users, and yields its errors, or its outcome and what the adapter of its port
`system.platform` composes, as `src/adapter/system/platform/linux/README.md` states: the
generation, the default flavor, the boot entry of every flavor in `flavors`, the order of the
flavors, `homes`, `manifests`, what the bootloader places as `bootloader`, and `command`. A
machine whose configuration selects no platform yields the error at `system.platform`. It adds
`reference`, the reference of the machine, `module_system.reference.machine` of the tree and the
instances of the check of its configuration, which the generation contains as `reference.json`,
and it adds to the generation its `closure`, the `memory_image`, the system in memory a
deployment starts, assembled from `memory_machine` with the processor, the network interfaces and
the keys of the early remote shell of the configuration, and the `memory_stick` of that image.
`reference` takes the directory of a configuration and `self` and yields the page of that
machine, which the flake offers as `lib.<system>.reference`, and `offer_page` is the page of the
tree alone, which the flake offers as `packages.<system>.reference`. `realization_offers` reads the
offers of one channel of the interface `linux` from an outcome, where a case reads them outside an
adapter, and `home`, `printable_value` and `reference_page` are part of `linux`, which the adapter
of the platform reads.

`packages.cymenixos_command`, which the flake offers as `packages.<system>.cymenixos` to an account
on a host without a generation of CymenixOS, is the `command` of `command_machine`, a directory of
files of a configuration that `configuration` resolves, which selects the adapters whose offers that
command takes, as `command/machine/README.md` states.

`account` builds the homes an account owns, the successor of home-manager. It takes `machine`, the
configuration of the machine, and `configuration`, the configuration of an account, which
`configuration_errors` of `core.authority` checks: its authority is the account, and it states
the entry of that account in `preferences` alone. The entry replaces the entry the machine states
for that account, whole and never merged, and the machine with it is assembled as `machine`
assembles it, so its roles and its checks are those of the machine. It yields its errors, those of
the configuration or of the machine with the entry, or `homes`, the generation of the home of the
account in every flavor, which the account switches to with `cymenixos home switch` without
privilege.

`memory_machine` assembles the system in memory into which `cymenixos deploy` brings a machine
through kexec, from the files of its configuration and the values of the machine, as
`memory/machine/README.md` states, so no code of the platform selects an adapter, and `disk_image` writes the images of the
disks of a machine, such as the image of that system. The generation `machine` yields contains the
parts of its deployment: `closure`, the closure of the generation, and `memory_image`, the image
of the memory machine with the processor of the machine, its console on `tty1` and root admitted
by the keys of the endpoint of its unlocking, where it has one, the keys its remote shells
authorize for the `account` of the endpoint, or for every account where it names none, and by the keys of
`root` of the remote shell of every flavor, so a machine without an unlocking deploys as well.
The system in memory takes the host name of the default flavor and the domain of its discovery of
names, `local` where it states none, and its image contains beside `memory.tar`, `generation`, `start`
and `start-closure` the file `host-name`, the name it announces through multicast DNS, such as
`oro.local`, and `host-key-path`, the file of the host key of its remote shell, so a deployment
finds the system in memory by that name whatever address its lease gives it, seeds a host key of
its own into that file and admits the system by that key alone. `emulation` starts a machine in QEMU for the
gates and for the checks of a machine flake, as `../emulation/README.md` states.

`extension` takes the `sources` of a consumer and yields the platform with the tree of CymenixOS
and those sources merged, so a consumer brings ports and adapters of its own, such as the model of
its hardware.

`cymenixos` is the one argument of every module of the tree: the module system and the concepts
of the core, `ports`, `tree`, `packages`, `linux`, the parts of this platform such as its `paths`,
its structures and its menus, and the programs of the platform: `invocation_program`, which writes a list of invocations as a
program of the shell, as `invocation_program/README.md` states, and `root_composition`, with which
the init of a flavor composes the root of its flavor, as `root_composition/README.md` states. A file of a
configuration takes the flake of CymenixOS instead, whose `lib.<system>` is this platform without
its packages, with the core and with `ports`, the constructors of `configuration_constructors`;
the platform receives the flake as `flake` and hands every file that flake with its own library,
so the files of a machine with `extensions` reach the ports of those extensions too.
`configuration` resolves a directory of a configuration into its
value, as `docs/ARCHITECTURE.md` states under "The files of a configuration", and `load` resolves
it and assembles the machine, with the tree of every directory of its `extensions` merged in. The
flake hands the platform to a consumer as `lib.<system>`, with the packages of nixpkgs and
`cymenixvim`, the editor of the input of the same name, so a configuration names it as
`cymenixos.legacyPackages.<system>.cymenixvim` like every other package, and the tree of the sources of that
input, its configuration of neovim, as `cymenixos.legacyPackages.<system>.cymenixvim.source`. The platform builds
that editor anew from those sources with its own packages, so it links nothing of systemd either.

# Linux

The platform Linux. It walks the tree of ports, the roots `system`, `flavors` and `preferences` of
`src/adapter` of CymenixOS and of the `src/adapter` of every consumer in `sources`, and hands every
declaration the core, the tree as `ports`, the packages of nixpkgs with those of `packages` in their
place, the packages patched to the Filesystem Hierarchy Standard, the writer of plans, the
transition program, the families of the crates as `crate_families`, the wrapper of capabilities,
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
of the hierarchy that a graphical session runs once it has started,
`paths.runtime_directory`, `/run/user`, the directory below which every account has its runtime
directory by its identifier, and `paths.home_environment`, `.local/state/cymenixos/home/environment`
below the home of an account, the file of the variables of the sessions of the generation of the
home the account runs now, which the login shell of the account reads, and `paths.home_services`,
`.local/state/cymenixos/home/services`, the services of that generation, which the account
services start for the account, and `paths.font_cache`, `/usr/lib/fontconfig/cache`, the cache of
fontconfig for `/usr/share/fonts` that the hierarchy builds with the generation and the fontconfig
of the machine reads. Eight parts are what several
adapters of one tool share. Three of them are each a function of the core, the ports where it needs
them and the packages of the adapter that calls it: `grub_menu`, the menu of GRUB that
`grub_libreboot` and `grub_bios` write; `file_system_declarations`, the declarations of `ext4`,
`btrfs` and `vfat` that the adapters of a partition and of a volume implement; and `terminal_login`, the login
on a terminal that `agetty` and `elogind` run. The fourth, `image_writer`, is a function of the
core and the packages of the adapter that calls it: the start of the writer of an image of the
first generation, its root and its errors, which `image` and `optical_image` share. The fifth,
`font_configuration`, needs none of them: it is the preference of a family of fonts that the
adapters `fontconfig` of the machine and of a person write. The sixth, `boot_menu`, needs none of
them either: the menu of the first generation that the writers of the disks place beside the boot
files, and the one place of the order of the flavors, of the activation parameter of a flavor and
of the location of a boot file below the mount point of the boot files, which the platform, the
menu of GRUB and the writers of the disks read. The seventh, `pool_layout`, is a function of the
core and the packages of the adapter that calls it: the outcome of a pool of a partition table,
which `gpt` and `mbr` share, with the partitions its firmware adds, the identifier of every copy of a
partition, the file system of the EFI system partition and the table of every disk, which the
command line `cymenixos` writes. The eighth, `signature_probe`, is a function of
the core and the packages of the adapter that calls it: the program that finds what a device
contains, which the installation of every layer of the storage shares. `applications` is what several adapters of the
applications of a person share, each a function of the packages of the adapter that calls it:
`default_variables`, the variable that names the default adapter of a role, such as `EDITOR`, by the
name its caller passes; `chromium_arguments`, the command line of a program built on Chromium for
the display protocol of the desktop of its user; `chromium_family`, a function of `cymenixos`
instead, what every browser of the family of Chromium shares, by the name of its adapter and its
distribution; and `argument_package`, a package whose program starts with the arguments it
receives. `bus_name_readiness` makes a service of
the init ready once its daemon owns a name on the bus of the system, for every adapter whose
daemon others reach through the bus. `checkout` is the step of the activation of a home that copies
a tree of the store to a path of the home as a writable tree of the account, only while nothing
exists at that path, for every role whose configuration a person keeps as a checkout of its own,
such as the flake of the machine and the configuration of an editor. `i686_layout` lays out drivers
of 32 bits as one package of the hierarchy, their libraries below `/usr/lib32` and their vendor
files below `/usr/share` under names of their own, for every adapter of graphics. The platform yields
`structures`, `session_environment`, these
eight parts, `applications`, `bus_name_readiness` and `i686_layout` as well, and `packages`, the packages it hands
every declaration, so that a gate runs a program of the machine, such as Hyprland, from the same
package the machine runs.

`machine` assembles the configuration of a machine, its roots `system` and `flavors` and the
preferences of its users, and yields its errors, or its outcome, the generation of every flavor,
the entries of the generation of every flavor and the manifest of its instances, and the
generation of the machine, which contains `flavors.json`, with the default flavor and every
flavor, `reference.json`, the reference of the machine, `module_system.reference.machine` of the
tree and the instances of the check of its configuration, which `cymenixos explain` reads and which
the machine also yields as `reference`, `reference.html`, the page of that reference that
`reference_page` writes, `cymenixos`, the command `cymenixos` of the generation, which every
transition into it runs, and every flavor below `flavors`. `reference` takes the directory of a
configuration and `self` and yields the page of that machine, which the flake offers as
`lib.<system>.reference`, and `offer_page` is the page of the tree alone, which the flake offers as
`packages.<system>.reference`. The generation of a flavor
is its file hierarchy, so a
flavor without a node at `base.hierarchy` is an error at that node, and it contains at
`homes/<name>` the home of every user the preferences bind in that flavor, built by `home` from
the directory of the services of that user the account services of the flavor name in their
interface, and from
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
through kexec, as `memory_machine/README.md` states, and `disk_image` writes the images of the
disks of a machine, such as the image of that system. The generation `machine` yields contains the
parts of its deployment: `closure`, the closure of the generation, and `memory_image`, the image
of the memory machine with the processor of the machine, its console on `tty1` and root admitted
by the `authorized_keys` of the endpoint of its unlocking. `emulation` starts a machine in QEMU for the
gates and for the checks of a machine flake, as `emulation/README.md` states.

`extension` takes the `sources` of a consumer and yields the platform with the tree of CymenixOS
and those sources merged, so a consumer brings ports and adapters of its own, such as the model of
its hardware.

`cymenixos` is the one argument of every module of the tree: the module system and the concepts
of the core, `ports`, `tree`, `packages`, `linux`, the parts of this platform such as its `paths`,
its structures and its menus, and the programs of the platform such as `plan_file`. A file of a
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

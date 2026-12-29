# Root composition

`linux.root_composition`: the library with which the init of a flavor composes the root of its
flavor. The init reads the values the selected adapters of its flavor offer in the channel `root`
of the interface `linux` and hands them to `root` as `offers`, with its own work as `init_offer`,
none by default, which the composition fills against the structure of the channel `root` and
writes after every offer, the `userland` of the flavor, the program of the init as `init_program`
and the offers of the bootloader in the channel `bootloader` as `bootloader_offers`, none where the
machine has no bootloader. `root`
yields the `entries` of the generation and the `errors` of its session variables, and the platform
writes the entries beside the kernel, the initramfs, the manifest and the homes of the flavor.

## The entries

The root states every managed path of the machine as an entry, as "The platform Linux" in
`docs/ARCHITECTURE.md` describes them: the directories and links of the Filesystem Hierarchy
Standard with `/usr` merged, the mirrors `/usr/bin`, `/usr/lib`, `/usr/lib32`, `/usr/libexec`,
`/usr/share` and `/usr/include` of the programs of the generation, every configuration file as a
real file with its mode, every offered link, and every privileged program as a real file with its
mode, by default `4755`, and with its capabilities where it names them.

The programs of the generation are one environment of the loader of the platform, of the packages
of the userland of its flavor, of the program `cymenixos`, which `command_composition` of the
platform wraps with every `programs` and `variables` of the `command` the adapters offer, so
`/usr/bin/cymenixos` switches, boots and rolls back the machine from the shell of an administrator,
of every program the roles of a home offer, `home_offers`, since a home has no programs of its
own, and of every offered program, with the programs of `sbin` joined to those of `bin` under their own
names, and with every offered package output beside the usual outputs of each program. Every
program of the `program_caches` it receives runs once, after every program is in the environment,
with the path of the environment as its first argument, so the adapter that knows a cache, such as
the cache of the fonts, of the themes of icons or of the media types, builds that cache into the
environment, and the root names no tool of a cache.

Beside the loader of the platform, whose `ldconfig` writes the cache of the loader, the root names
no tool of its own: it takes every tool from the userland of its flavor. `/usr/bin/sh` is a link to
the shell of the userland, the activation starts the rescue shell of the platform when an
invocation fails, the privileged programs of the userland come first among the privileged
programs, and every account of a service has the refusal of the userland as its shell.

The program of the graphical session at the path of the platform,
`cymenixos.linux.paths.graphical_session_program`, belongs to the root: it runs every program the
root receives as `graphical_session_programs`, side by side, since each of them runs as long as the
session, beside `start_report`, which tells the person what the start went on without, and waits for
all of them. It does nothing where it receives none, so a desktop always runs it and never names the adapter that fills it.

The accounts of the generation are the records the root receives, root among them from the port
`system.users`.

The root adds `/etc/nsswitch.conf`, which names the files of the accounts, `/etc/ld.so.conf`,
which names `/usr/lib` and `/usr/local/lib`, `/etc/profile`, which sets the `PATH` of every login
shell to `/usr/local/bin` and `/usr/bin` and reads no home, `/etc/shells`, which names the login shells of the
userland and the shell of every account, and `/etc/environment` with every session variable it
receives, one line for each name: where several offers state the same name, such as
`LD_LIBRARY_PATH` from the scanner, the sound server and the graphics, the line joins their values
with a colon in the order the offers arrive, since `pam_env` retains only the last line of a name.
The line `hosts` of `/etc/nsswitch.conf` queries `files` first, so `/etc/hosts` always wins, then
every host name source it receives, then `dns`, and every other database of the C library, such as
`rpc`, reads its files; it names no database of another tool, such as sudo. `/etc/hosts` begins
with the table of `localhost`, `127.0.0.1` and `::1`, and joins every table of host names it
receives, in the order the offers arrive, such as the names of the machine itself and the block
lists of the flavor, so a program of the machine reaches another at `localhost` with or without a
host name and a network connection. The network data of the name service switch is
`/etc/services` and `/etc/protocols` of iana-etc, `/etc/rpc` of glibc, `/etc/host.conf`, which
returns every address of a host, and an empty `/etc/netgroup`. `/etc/os-release` and
`/etc/lsb-release` name the operating system CymenixOS.

## The programs

Every program of the root is a list of invocations that `invocation_program` writes as a program of
the shell, which runs them in the order of the list. An offer states its invocations in `phases`,
one list for each of the phases `preparation`, `start`, `transition`, `home_activation`, `completion`,
`provisioning`, `boot` and `signature`, and the mounts of the start in `mounts`, each a
`mount_point` with its `invocations`. The start goes on without a mount that nothing of the system
needs and covers its mount point, as `absent_pools` states. Within a phase, the invocations of the offers come in the
order the offers arrive, and those of the bootloader follow them.

The program `activation` runs while the machine starts. It mounts `/run` in memory with the command
`memory_mount` of the userland, creates `/tmp` and `/dev/shm` with the command
`directory_creation`, since a root that every start renews and the devices of the kernel begin
without them, and mounts each in memory, where the kernel gives the root of each the mode `1777`,
so `shm_open` creates the shared memory of POSIX in `/dev/shm`. It creates `/dev/pts` and mounts
the pseudo terminals of `devpts` there, with the mode `0620` for every terminal and `0666` for
`/dev/ptmx`, so a terminal, `ssh` and every program that opens a pseudo terminal works, mounts the
control groups of the second version at `/sys/fs/cgroup`, which the registry of sessions and every
engine of containers read, mounts `pstore` at `/sys/fs/pstore`, so the last lines of the kernel
before a crash, which the firmware retains, are readable after the next start, and mounts
`securityfs` at `/sys/kernel/security`, so the state of the lockdown of the kernel, which an
anti-cheat such as EAC reads, and the event log of the TPM are readable. Then it runs the phase
`preparation`, lets `cymenixos activate` write every entry, realize the accounts and mark the
generation as the current one, runs the invocations of every mount, each after every mount point
above it, so `/boot/efi` waits for `/boot`, and runs the phase `start`. It creates `/run/lock`,
raises the loopback interface `lo`, which the kernel creates down, writes the cache of the loader
with `ldconfig`, runs the phases `transition`, `home_activation` and `completion`, and hands over to the program of
the init of its flavor. It mounts no file system of a firmware: the variables of UEFI arrive in the
phase `start` from the platform of the firmware.

The program `switch` runs after `cymenixos switch` has activated a generation: the phase
`preparation`, the creation of `/run/lock`, the loopback and the cache of the loader, then the
phases `transition`, `home_activation` and `completion`, so the services of the new generation start only once the
transition is done.

With a bootloader, the program `boot` runs the phase `provisioning` and then the phase `boot`, so
an invocation of the boot finds every key a provisioning writes, such as the host key of the
endpoint of the unlocking in the archive of the early files; `cymenixos boot` runs it once it has
installed the boot files, before it writes the menu. The program `signature` runs the phase
`signature`, once `cymenixos boot` has written the menu and removed the boot files no generation
names any longer, so an invocation signs the menu, the boot files and the archive of the early
files as they now are and no removal takes a signature away.

## The records

The records are `configuration.json`, the entries; `accounts.json`, which joins the account
records to the service accounts of the adapters, each with its groups and every group a
membership it receives names for it; and `groups.json`, the groups the adapters state. Beside
them the generation contains `tree`, the tree of the flavor built from `configuration.json`, as
`flavor_tree/README.md` states, named after the flavor the init adapter hands it as `flavor`.

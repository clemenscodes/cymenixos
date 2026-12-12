# Linux

The adapter `linux` of the port `flavors.(flavor).base.hierarchy`. A generation is a directory with
its plans and its records, and it states every managed path of the machine as an entry, as "The
platform Linux" in `docs/ARCHITECTURE.md` describes them: the directories and links of the
Filesystem Hierarchy Standard with `/usr` merged, `/tmp/.X11-unix` and `/tmp/.ICE-unix` of root with
the mode `1777`, so the first X server of an account, such as Xwayland, finds the directory of the
sockets of X11 owned by root instead of creating it as that account, the mirrors `/usr/bin`, `/usr/lib`,
`/usr/lib32`, `/usr/libexec`, `/usr/share` and `/usr/include` of the programs of the generation, every
configuration file as a real file with its mode, every contributed link, and every privileged
program as a real file with its mode, by default `4755`, and with its capabilities where it names
them. The programs of the generation are one environment of the loader of the platform, of the
packages of the userland of its flavor, of the `programs` of its settings, of the program
`cymenixos` of the platform, so `/usr/bin/cymenixos` switches, boots and rolls back the machine
from the shell of an administrator, and of every contributed program, with the programs of `sbin` joined to those of `bin` under their own names, and with every
contributed package output beside the usual outputs of each program. Where several programs bring
data of the shared MIME database or desktop entries, the environment contains the database of
`update-mime-database` and the cache of `update-desktop-database` over all of them. Where its
programs bring fonts, the environment contains the cache of fontconfig for `/usr/share/fonts` at
`cymenixos.linux.paths.font_cache`, `/usr/lib/fontconfig/cache`, built with the generation, so neither
the activation nor the start of a program builds one. Every icon theme
below `share/icons` that several programs fill, or that one program fills without a cache of its
own, receives a new `icon-theme.cache` from `gtk-update-icon-cache` over all of its icons; a theme
of one program with its own cache keeps it. Every program of the `program_caches` it receives runs
after them with the path of the environment, so a port that brings the tool of a cache builds that
cache into the environment.

Beside the loader of the platform, whose `ldconfig` writes the cache of the loader, and the
programs that build the caches of its environment, the hierarchy names no tool of its own: it
takes every tool from the userland of its flavor. `/usr/bin/sh` is a link to the shell of the
userland, the activation starts the rescue shell of the platform when a step fails, the privileged
programs of the userland come first among the privileged programs, and every account of a service has the refusal
of the userland as its shell.

The program of the graphical session at the path of the platform,
`cymenixos.linux.paths.graphical_session_program`, belongs to the hierarchy: it runs every program the
hierarchy receives as `graphical_session_programs`, side by side, since each of them runs as long
as the session, and waits for all of them, and does nothing where it receives none, so a desktop always runs it and never names the adapter that fills it.

The accounts of the generation are the records it receives, root among them from the port
`system.users`.

The adapter adds `/etc/nsswitch.conf`, which names the files of the accounts, `/etc/ld.so.conf`,
which names `/usr/lib` and `/usr/local/lib`, `/etc/profile`, which sets the `PATH` of every login
shell to `/usr/local/bin` and `/usr/bin` and then, only where the account owns its home, reads
the variables of the generation of the home it runs now at `paths.home_environment` of the
platform, so a login shell, greetd and the account services take them with the rights of the account and root
never reads a file an account can change, `/etc/shells`, which names the login shells of the
userland and the shell of every account, and `/etc/environment` with every session variable
it receives, one line for each name: where several contributions state the same name, such as
`LD_LIBRARY_PATH` from the scanner, the sound server and the graphics, the line joins their values
with a colon in the order the contributions arrive, since `pam_env` keeps only the last line of a
name. The line `hosts` of `/etc/nsswitch.conf` queries `files` first, so `/etc/hosts` always wins,
then every host name source it receives, then `dns`, and `sudoers` and `rpc` read their files. `/etc/hosts` joins every table of
host names it receives, in the order the contributions arrive, such as the names of the machine
itself and the block lists of the flavor, and exists only where it receives a table. The network data of the name service
switch is `/etc/services` and `/etc/protocols` of iana-etc, `/etc/rpc` of glibc, `/etc/host.conf`,
which returns every address of a host, and an empty `/etc/netgroup`. `/etc/os-release` and
`/etc/lsb-release` name the operating system CymenixOS.

The plan `activation` runs while the machine starts: it creates `/tmp` and `/dev/shm` with the
command `directory_creation`, since a root that every start renews and the devices of the kernel
begin without them, mounts `/run`, `/tmp` and `/dev/shm` in memory with the
command `memory_mount` of the userland, where the kernel gives the root of each the mode `1777`,
so `shm_open` creates the shared memory of POSIX in `/dev/shm`,
creates `/dev/pts` and mounts the pseudo terminals of `devpts` there, with the mode `0620` for
every terminal and `0666` for `/dev/ptmx`, so a terminal, `ssh` and every program that opens a
pseudo terminal works,
mounts the control groups of the second version at `/sys/fs/cgroup`, which the registry of
sessions and every engine of containers read, mounts `pstore` at `/sys/fs/pstore`, so the last
lines of the kernel before a crash, which the firmware keeps, are readable after the next start, mounts `securityfs` at `/sys/kernel/security`, so
the state of the lockdown of the kernel, which an anti-cheat such as EAC reads, and the event log of
the TPM are readable, lets `cymenixos activate` place every entry, realize the accounts and mark the generation as the
current one, creates `/run/lock` with the command `directory_creation`, writes the cache of the
loader with `ldconfig`, follows every step of `steps.start`, every mount among them after the
mount of every mount point above it, as the `mount_order` of the core states, so `/boot/efi`
waits for `/boot`, and every step of `steps.transition`,
then every step of `steps.completion`, which follows every other step of the plan, and hands off
to the program of the init of its flavor. After the activation, which places the modules of the
kernel, the step `firmware_variables` mounts efivarfs at `/sys/firmware/efi/efivars` where the
firmware offers it, where `/sys/firmware/efi` exists, loading its module first with `modprobe`,
since the kernel does not load the module of a file system by itself where it finds no
`/sbin/modprobe`, so every machine and the system in memory of a deployment read and write the
variables of the firmware, such as the entries of a flavor the firmware starts. The plan `switch` follows the transition and the
completion steps alone, after `cymenixos switch` has activated the generation, so the services
of the new generation start only once its steps are done, and it marks the points
`runtime` and `activation` with the command `marker` of the userland. A contributed step follows the
steps `runtime` and `activation` it needs, and the step `activation` follows every step of
`steps.preparation`, which runs after `runtime`; the plan `switch` follows the preparation steps as
well, after the switch has activated the generation. The records are `configuration.json`, the
entries; `accounts.json`, which joins the account records to the service accounts of the adapters,
each with its groups and every group a membership it receives names for it; `groups.json`, the
groups the adapters state; and `boot.json`, the boot entry with the `menu` and the `files` of the
interface of the bootloader, whose parameters leave out `init`, since a record of a generation
cannot name the generation; `cymenixos boot` adds it. Beside `boot.json`, the plan `boot` follows
every step of `steps.provisioning` after the point `runtime` and every step of `steps.boot` after
the point `activation`, which waits for every provisioning, both marked with the command `marker`
of the userland, as the plan `switch` does, so a step of the boot reads the same order as a step
of the transition and finds every key a provisioning places, such as the archive of the early
files the host key of the endpoint of the unlocking; `cymenixos boot` follows it once it has installed the boot
files, before it writes the menu. The plan `signature` follows every step of `steps.signature`
after the same points, once `cymenixos boot` has written the menu and removed the boot files no generation names any
longer, so a step signs the menu, the boot files and the archive of the early files as they now
are and no removal takes a signature away. The images of the kernel and of the initramfs
are beside them, with `initramfs_modules`, the directory of the modules the initramfs contains, so
an installer compares them with the drivers of a real machine, and the platform adds the manifest
of the flavor.

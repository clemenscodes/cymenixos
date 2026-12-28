# The platform port and the end of contributions

A working note, as `CLAUDE.md` says of every file below `docs/plans`: it decides nothing. The
decisions it rests on are the entries of the owner of 2026-12-13 in `docs/ROADMAP.md`. The survey
behind it ran on 2026-12-13 across every port and adapter below `src/adapter`.

## The decisions it follows

- A port defines the interface of its concept and knows no path, no FHS, no Linux, no tool and no
  adapter.
- An adapter yields nothing but the interface of its own port. No adapter contributes to another
  port, and no adapter knows another adapter, its steps or its tools.
- What an adapter needs at run time has one form: the ports it depends on and their interfaces.
- The owner approved neither plans nor steps.
- The platform is a port. Its adapter `linux` wires the selected adapters into a running Linux; an
  adapter for Windows or macOS would do the same for its system, and everything above goes on working.
  Where it lives and how it composes follow igris: the port of the kernel states the interface of
  the system, and the machine is composed by pull.
- The port `flavors.(flavor).base.hierarchy` goes.
- An adapter may be built for another adapter only explicitly, as `age_nitrokey` is built for age
  with a Nitrokey. An adapter not explicitly built for the platform adapter `linux` works with every
  platform adapter.

## What the survey found

### Contributions

About 290 contributions from 178 adapters reach 20 ports. Nearly all of them are the Linux
realization of the contributor's own tool:

| Receiving port | Contributions | Their content |
|---|---|---|
| `flavors.base.hierarchy` | 88 | programs, files below `/etc`, links, directories, accounts, groups, privileged programs, caches, steps of the plans |
| `flavors.startup.init` | 40 | services, start and shutdown steps, bus name probes |
| `flavors.startup.initramfs` | 23 | modules, steps, contents, files, microcode, firmware |
| `flavors.hardware.devices` | 19 | udev rules, device kinds |
| `preferences` | 18+ | home files, programs, variables, services, persistence |
| `flavors.security.authorization` | 18 | polkit providers, realizations, grants |
| `flavors.services.message_bus` | 13 | D-Bus providers and accesses |
| `flavors.security.authentication.stack` | 13 | PAM services, factors, participants |
| `flavors.startup.kernel` | 12 | modules, parameters, tunables, module sets |
| `flavors.network.protection.firewall` | 11 | openings, bridges |
| others | about 25 | bootloader early files and file systems, unlocking locations, persistence, task scheduler, portals, shells, hypervisor hooks |

Three kinds remain once the Linux realization is set aside:

- **Policy about another concept.** Authorization grants and the actions of a resource, the
  authentication of a purpose (elevation, remote login, confirmation, screen unlock), firewall
  openings and guest networks, durable state. Each belongs to the port that owns that concept, in
  neutral terms; the tool vocabulary (polkit action identities, PAM, interface names) stays in the
  adapter.
- **Real needs of another concept.** A desktop needs key bindings of the panel, the capture tools
  and the dictation; a shell needs the initialization of the selection, prompt, navigation and
  multiplexer; the portals need a file chooser; the authentication needs the factors of its methods
  and the participant of the keyring; the command needs the elevation program and the token module;
  the package store and the containers need timed tasks; the lighting needs the guest lifecycle of
  the hypervisor. Each becomes a dependency of the consumer on that port, with a neutral interface
  field. Several are missing today.
- **Undeclared needs.** polkit, rtkit, avahi and NetworkManager use the message bus without
  depending on it.

### Ports that know Linux, the FHS or a tool

Nearly every port of the start chain and of the storage names Linux or paths: kernel modules and
sysctl, initramfs steps and files, `/dev` paths, `/dev/mapper`, mount points and options, GPT GUIDs,
GRUB device syntax, the kernel keyring, FIDO2 relying parties. The application ports took their
interface from `cymenixos.linux.structures.applications` (desktop entries, window classes); they now
take it from `src/core/applications`, and the adapters for Linux offer the desktop entry and the
window class in the channel `applications`. Around them, authorization, authentication, message bus and devices take their reception from
`cymenixos.linux.structures`; the shell keys its initialization by `z_shell`; the desktop names
`hyprland_socket`; the locale and the region name glibc locales; the keyring names the Secret
Service. `src/core` itself names GPT, device mapper, PAM participants, glibc locales, kernel
parameters and the plans.

### Adapters that are Linux without saying so

Of about 190 adapters, all but a handful are Linux adapters: every one uses Linux paths, udev, PAM,
D-Bus, kernel modules or the helpers of `cymenixos.linux`, which about 90 adapter files reach into.
Only these come out neutral, some with a caveat: the firmware platforms `bios` and `libreboot`, the
pool `memory`, the nested subpool, the factor `passphrase`, the disks `device`, the block list
`stevenblack`, and the shell tools fzf, television, starship, direnv, zoxide and herdr, which still
need Nix and a POSIX shell.

### Adapters that know other adapters

- Step names of the hierarchy (`runtime`, `activation`, `lock_directory`) in about 30 adapters, and
  of cpio (`devices`, `modules`, `device_preparation`, `block_devices`, `resumption`, `console`,
  `/sysroot`) in about 15.
- polkit knows the groups of sudo and installs the packages of other adapters; dropbear knows the
  pipe and challenge of cryptsetup; zfs knows the kernel `linux` and GRUB; cachyos_eac knows zfs;
  memory_image knows squashfs, cpio and the activation; NetworkManager reads the manifest to learn
  whether an authorization adapter is chosen; sunshine demands a PulseAudio socket and sets ACLs on
  it; podman emulates docker; quickshell knows Hyprland, PipeWire and swaync; the session audio
  assumes the server is PipeWire; neomutt and isync know GnuPG and notmuch; yazi, vscode and others
  know git and neovim.

### The platform today

`src/adapter/platform/linux` is no port and no adapter: a function called once from `flake.nix`,
with a bag of helpers that adapters and ports reach into. After the assembly, `machine_value`
composes the generation by hand: the hierarchy of each flavor or a bare generation, the homes from
the contributions to `preferences`, the boot entry with `init=`, the manifest and the images.

### The approved structure of igris

The plugins the owner approved compose by pull: every port depends on the ports it needs and calls
their api, and nothing is contributed. The init pulls the root content of userland, logging, login,
devices and detection; the file system of a partition fills itself from the boot files of the
bootloader and the root content of the users and the init; the bootloader pulls the kernel and the
initramfs of every flavor; a `handoff` port mounts the root and hands over to the init. Those
plugins still name paths and Linux in their api, which the decisions of 2026-12-13 no longer allow.

## The way there

The owner answered the open questions on 2026-12-13 with "so wie igris das regelt" for the location of
the platform and the composition, and "weg" for the plans.

1. No port `platform`. The port `flavors.(flavor).startup.kernel` states the interface of the system
   as a value, such as `Linux`, and the adapter `linux` of the kernel sets it. Every adapter whose
   program depends on the kernel states the interfaces it supports; the assembly reports an adapter
   that does not support the interface of the selected kernel.
2. Composition by pull. Every port depends on the ports it needs and reads their interfaces, as the
   plugins of igris do: the init reads the content of the root its dependencies offer, the file
   system of a partition fills itself from the boot files of the bootloader and the root content of
   the users and the init, the bootloader reads the kernel and the initramfs of every flavor, and a
   handoff mounts the root and hands over to the init.
3. Every contribution, every reception, the port `hierarchy` and the composition by hand in
   `machine_value` leave the tree.
4. Plans, steps and the executor `cymenixos plan` leave entirely, in Nix and in the crates.
5. Every policy goes to the port that owns its concept, every real need becomes a dependency on a
   neutral interface field, and every undeclared need is declared.
6. Every port and `src/core` lose their paths, their Linux and their tools; what they named moves
   into the adapters.
7. The helpers of `cymenixos.linux` that serve one tool move into the adapters of that tool.
8. The gates `minimal` and `machine` start the machine at every step of the way.

## The design

This section binds every agent that works on the rebuild. Where the plugins of igris leave a form
open, it states the form the rebuild uses.

### The module system

- A port states `adapters`, `adapter_cost`, `markers`, `dependencies`, `settings`, `interface`,
  `collection`, `admission` and `binding`. It states no `reception`.
- An adapter states `port`, `name`, `settings`, `dependencies`, `kernel_interfaces` and
  `implementation`. Its implementation yields `interface` and `errors` and nothing else. There are
  no `receivers`, no `contribution`, no `optional_contribution`, and no contribution records.
- `kernel_interfaces` is the list of the interfaces of the system an adapter supports, empty for an
  adapter whose program does not depend on the kernel. The interface of the system is the field
  `interface` of the interface of `flavors.(flavor).startup.kernel`, a text its adapter sets, such
  as `linux` for the adapter `linux`. The assembly reports every selected adapter whose list is not
  empty and lacks the interface of the kernel of its flavor; an adapter below `system` or
  `preferences` is checked against the kernel of every flavor.

### Composition by pull

A port that offers something to the running system offers it in its own interface, in the terms of
its concept, and the port that needs it depends on it and reads it. Every such field is neutral: it
names no path, no tool and no system. Where a field offers something only one kind of system
reads, such as a tree of files, its value is opaque to every port, and the adapters that write and
read it agree through the interface of the system that both state in `kernel_interfaces`.

The fields every port may state in its interface, with the same name and the same structure from
`src/core`, wherever its concept offers them:

| Field | What it offers |
|---|---|
| `root_content` | the files the adapter writes in the root of its flavor, an opaque tree |
| `services` | the programs the init supervises, in the structure of `core.services` |
| `service_identities` | the identities its services run as, with their memberships |
| `drivers` | the drivers of the kernel its programs need, opaque names |
| `device_rules` | the rules of devices its programs need, an opaque tree |
| `early_content` | what the start needs before the root is mounted, in the structure of `core.startup` |
| `home_content` | the files, services and variables of an account, per account |
| `policies` | its grants, authentication services, openings and durable state, each in the structure of the concept that owns it |

The ports that read them:

- The init of a flavor depends on every port of its flavor that offers `services`, `root_content`,
  `service_identities` or `device_rules`, and its interface offers the content of the root of its
  flavor and the program of process one.
- The kernel depends on every port that offers `drivers`, the initramfs on every port that offers
  `early_content`.
- The account services depend on every port of the preferences that offers `home_content`.
- The authorization, the authentication, the firewall and the persistence depend on every port that
  offers `policies` of their concept.
- The bootloader depends on the kernel, the initramfs and the init of every flavor.
- The disks of the machine depend on the bootloader, the pools, the file systems and the init of
  every flavor and the account services, and their interface offers the generation.

Every dependency of this kind is optional, so a port without an adapter reaches nothing.

### Starting and switching

There are no plans, no steps and no executor `cymenixos plan`. The initramfs adapter writes its own
program that mounts the root and hands over to the init, the init adapter writes its own stages, and
every adapter that needs work at a start states it as a service that runs once. The transition of
`crates/transition` writes a generation and asks the init, through the program its interface
offers, to bring the running system to the services of the new generation.

### The waves

1. The module system: `kernel_interfaces`, the interface of the kernel, the check of the assembly.
2. The fields of composition in `src/core` and their readers: init, kernel, initramfs, account
   services, authorization, authentication, firewall, persistence, bootloader, disks.
3. Every adapter moves its contributions into the fields of its own port, subtree by subtree, and
   states `kernel_interfaces`.
4. The hierarchy, the contributions, the receptions and `machine_value` composition leave.
5. Plans, steps, `plan_file` and the crate `plan` leave; initramfs, init and transition take their
   own programs.
6. Every port and `src/core` lose their paths, their Linux and their tools.
7. nani and oro follow, and every gate of the three repositories is green.

### The mechanism of the pull, as built

- An adapter states `realizations`, the channels of the interface of its system it offers, and its
  implementation yields their values in `interface.realization.<channel>`: one value or a list, or
  `{ entries.<entry> = value; }` where an adapter outside an entry offers each entry another value.
  The assembly retains `realization` out of the interface every reader of the port receives.
- A reading adapter states the dependency `type.realizations "<channel>" <structure>`. It receives
  the list of `{ path; entry_names; value; }` of every selected adapter in its scope that offers the
  channel, ordered before it, every value checked and filled against the structure. A value that
  misses the structure is an error at `realization.<channel>` of its provider, and the reader then
  reports nothing of its own.
- A channel and its structure belong to the interface of the system, never to a port. For the
  interface `linux`, the structures live in `cymenixos.linux.structures`, which only an adapter that
  states `kernel_interfaces = [ "linux" ]` uses.

### The channels of the interface `linux`

| Channel | Structure | Reader today |
|---|---|---|
| `root` | `linux.structures.generation.activation_work` | hierarchy `linux`, until the init takes it |
| `services` | `core.services.structures.work.system` | init `runit`, `shell` |
| `early` | `core.startup.structures.work.early` | initramfs `cpio` |
| `drivers` | `core.startup.structures.work.kernel` | kernel `linux`, `cachyos_eac` |
| `devices` | `linux.structures.services.device_work` | devices `eudev` |
| `bus` | `linux.structures.services.bus_work` | message bus `dbus` |
| `authorization` | `linux.structures.permission.work` | authorization `polkit` |
| `authentication` | `linux.structures.security.authentication.work` | authentication stack `linux_pam` |
| `firewall` | the work structure of the firewall | firewall `nftables` |
| `persistence` | the work structure of the persistence | persistence `bind_mount` |
| `home` | the structure of the preferences | the homes of the platform |
| `boot` | `core.startup.structures.work.boot` | the bootloaders |
| `unlocking` | the locations of the unlocking | unlocking `cryptsetup` |
| `tasks` | the tasks of the task scheduler | task scheduler `snooze` |
| `portals` | the backends of the portals | portals `xdg_desktop_portal` |
| `shells` | the reception of the shells | shells `zsh` |
| `name_service` | the modules of the name service cache | `nsncd` |
| `account_services` | `core.services.structures.work.account` | account services `runit` |
| `hypervisor` | the hooks of the hypervisor | hypervisor `libvirt` |
| `tokens` | the arrival and the prompts of the tokens | hardware token `yubikey` |
| `shell` | the initialization of the shell of the session, code of a shell | shell `zsh` |
| `desktop` | the control protocols and the terminals | desktop `hyprland` |
| `applications` | `linux.structures.applications.application` | associations `xdg_mime`, desktop `hyprland`, display manager `sddm` |
| `keyring` | the protocol of the keyring | version control `git`, editor `vscode` |
| `locale` | the variables of a session of the locale | display manager `sddm` |

Every channel replaces the reception of the port of the same concept, with the same structure, so a
contribution becomes the value of its channel unchanged. The concepts that the channels `shell`,
`desktop`, `panel`, `multiplexer` and `directories` passed between roles are now dependencies of
the reader on the ports of its providers and neutral fields of their interfaces: the shell reads
the `aliases` of the terminals, editors, managers and remote storages of files, clients of the
version control, package managers and multiplexers; the desktop reads the `key_bindings` of the
dictation, the clients of the mail, the captures and the panels and the `agent` of the
authentication; the panel reads the `mailbox_directory` and the `announcement` of the
synchronizers of the mail; the multiplexer reads the `labels` of the assistants; and the
directories read the `collections` of the package managers. The channels `panel`, `multiplexer`
and `directories` are gone. The channel `shell` retains the initialization, code of a shell, the
channel `desktop` retains the control protocols, sockets of the compositor, and the terminals with
the class of their windows, and the channels `portals` and `tokens` retain the backends of the
portals of freedesktop.org and the arrival of tokens, all artifacts of Linux.

### The required channels

The receptions of these ports had the presence `requirement`, and their channels are required
now: every adapter that offers one of them states it in `required_realizations`, so a value that
no selected reader in the scope of its provider reads is an error at
`<node>.realization.<channel>`.

| Port of the old reception | Channel |
|---|---|
| `flavors.(flavor).base.hierarchy` | `root` |
| `flavors.(flavor).services.message_bus` | `bus` |
| `flavors.(flavor).security.authentication.stack` | `authentication` |
| `flavors.(flavor).security.authorization` | `authorization` |
| `system.storage.unlocking` | `unlocking` |
| `flavors.(flavor).base.name_service.cache` | `name_service` |

The adapters of the bootloader, the kernel, the initramfs and the init require none of them, since
a minimal system without a hierarchy runs them, as the gate `minimal` shows.

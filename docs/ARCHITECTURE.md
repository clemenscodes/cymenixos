# Architecture

This page states how the module system of CymenixOS is built. `docs/ROADMAP.md` contains the
decisions of the owner it rests on.

## The layers

Every concept belongs to exactly one layer, and the layer of a file follows from its path alone.

| Layer | Path | What it contains |
|---|---|---|
| domain | `core` | the model: its values, its rules and its ports, without IO and without state |
| application | `application` | the use cases, each driving the domain through its ports and owning the order of its steps |
| infrastructure | `adapter/<port>/<tool>` and `platform` | the adapters that fill the ports, and the platforms, each a composition of adapters without code of its own |
| presentation | the outputs of the flake and the programs below `crates` | what a person or a program reaches |

An inner layer never names an outer one: the core names no use case, no adapter and no tool, and
an adapter names only the ports its port depends on. Every tool is an adapter beneath its port,
and a second tool for the same port is a second adapter beside the first, so no caller changes. A
family of crates below `crates` has the same four layers: `core` contains a crate for every concept,
`application` is one crate, every adapter is a crate beneath the directory of its port, and every
program is a crate below `presentation`.

## The core of the module system

### A port

A port is a record the core declares. It names its concept and nothing of any tool.

```nix
# core/startup/bootloader/default.nix
{core}: let
  inherit (core.module_system) cost port structure type;
in
  port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    dependencies = {kernel = type.adapter core.startup.kernel;};
    settings = structure.closed "bootloader settings" {
      menu_timeout = structure.field type.integer {default = 5;};
    };
    interface = structure.closed "bootloader interface" {menu = structure.field type.text {};};
  }
```

| Field | What it states |
|---|---|
| `name` | the concept |
| `adapter_cost` | the cost of replacing one adapter of the port by another |
| `dependencies` | the ports whose interface an adapter of this port receives, each as a place: `type.adapter`, `type.option` or `type.list` of a port |
| `settings` | the settings every adapter of the port shares, each with the cost of a change of its value |
| `interface` | what the port offers to the ports that depend on it |
| `reception` | the structure of the contributions the port receives, or `null` |
| `markers` | the markers the port states, as a trait of Carte names its supertraits |

The general domain declares two markers, `authority.machine_marker` and
`authority.account_marker`, and a port states the one its places belong to: the machine or the
environment of an account.

### An adapter

An adapter is a constructor. Only an adapter knows its tool.

```nix
# adapter/bootloader/grub_bios/default.nix
{
  core,
  packages,
}: let
  inherit (core.module_system) adapter contribution structure type;
in
  adapter {
    port = core.startup.bootloader;
    name = "grub_bios";
    settings = structure.closed "grub_bios" {package = structure.field type.derivation {default = packages.grub2;};};
    receivers = [core.services.service_manager];
    implementation = {
      settings,
      dependencies,
      contributions,
    }: {
      interface = {menu = "...";};
      contributions = [(contribution core.services.service_manager {program = "...";})];
    };
  }
```

Its constructor takes the settings of its port and its own settings in one structure. A name that
both declare is an error of the adapter. The ports it contributes to are its `receivers`, and its
implementation receives its filled settings, the interfaces of its dependencies and the
contributions its port receives.

### A configuration

A configuration is an ordinary value that calls the constructors it selects.

```nix
cymenixos.machine {
  startup.bootloader = adapters.bootloader.grub_bios { menu_timeout = 3; };
  startup.kernel     = adapters.kernel.linux { package = vanix.kernel; };
  service_manager    = adapters.service_manager.runit {};
  accounts.clemens.environment = {
    text_editors = [ (adapters.text_editor.zed {}) (adapters.text_editor.vscode {}) (adapters.text_editor.neovim {}) ];
    theme = adapters.theme.catppuccin { flavor = "macchiato"; accent = "blue"; };
  };
  accounts.alice = {};
}
```

An account whose configuration states no environment, such as alice, owns its environment, and
builds and activates it without privilege.

An adapter that no configuration calls is never evaluated. There is no global fixpoint, no
`config` that every module reads, and no `mkIf`, `mkForce`, `mkDefault`, priority or merge.

### How many adapters a place takes

The type of a field of the core states it, as in Carte:

| Type | Adapters |
|---|---|
| `type.adapter core.startup.bootloader` | exactly one |
| `type.option (type.adapter ...)` | none or one |
| `type.list (type.adapter ...)` | any number |
| `type.map (type.adapter ...)` | any number, each under its name |

A list where the type expects exactly one adapter is an error of its type.

### The assembly

The use case `assembly` runs five steps.

1. **Check.** Every value is checked against its structure: closed fields, defaults and types.
   Every place accepts only an adapter of its port, and every value has the right authority, so
   an environment reaches no port of the machine.
2. **Order.** The ports are ordered by their dependencies. A cycle is an error that names it.
3. **Implement.** Every selected adapter receives its settings and the `interface` of every port
   its port depends on, never the internals of their adapters.
4. **Collect.** An adapter may return typed contributions, such as `Service`,
   `ConfigurationFile`, `DeviceRule`, `KernelModule`, `Program`, `AuthenticationRule` or
   `FirewallOpening`. Each goes to the port that receives it, and the adapter of that port
   translates it: `runit` turns a `Service` into a service directory. An adapter names the ports
   it contributes to as its `receivers`, so the build orders every contributor before its
   receiver, and a contributor that depends on its receiver is a cycle.
5. **Generation.** The result is a derivation with the boot files, the system tree, the services
   and the account database, and a manifest that records for every port its adapter, the digest
   of its settings and the cost of every change. A transition compares two generations through
   their manifests.

### Errors and tests

An error names its path in the configuration, such as
`startup.bootloader.menu_timeout: expected a duration, found a text`.

The tests are evaluations in `checks` that build nothing. Every rule has a test, including the
values that must not be expressible: two bootloaders, alice with a bootloader, and a default
editor that is not among the editors of its environment.

## Three levels

### The module system

The module system knows no machine. It is the port, the adapter, the structure, the field, the
types of places, the contribution, the cost, the assembly and the manifest, as Carte knows no
domain.

### The general domain

The general domain applies to every machine.

| Term | What it is |
|---|---|
| `Machine` | hardware on which software runs |
| `Account` | whoever has an environment on the machine; the radio of a car has none |
| `Authority` | the operator of the machine, `Authority::Machine`, or an account, `Authority::Account` |
| `Environment` | what an account configures for itself |
| `Configuration` | a value with exactly one authority |

Whom the machine serves without an account, such as the clients of a web server, is a value of
its services and no `Account`.

`Machine` and `Environment` are open structures, as in Carte. A package of concepts states an
extension, its fields and its specifications, and `composition` adds every extension to its
structure. Every field an extension adds has a default: an `Option` is empty and a list is `[]`.
A value contains the fields it states and no other. A place of an extension of `environment` takes
only ports with the marker of an account, and a place of an extension of `machine` only ports with
the marker of the machine.

### Packages of concepts

A package of concepts, such as `startup`, `storage`, `services`, `network`, `display` or
`security`, extends the general domain. CymenixOS ships the packages its machines need, and a
consumer may ship its own, such as `tuner` or `can_bus` for the radio of a car.

No field is required. A requirement arises from the dependencies of an adapter alone: `runit`
needs a filled port `kernel` whose processes are those of POSIX, and a machine that leaves it
empty is an error that names both sides.

| Machine | What it states |
|---|---|
| amaru | `hardware`, `startup`, `storage`, `services`, `network`, `display`, `security`, accounts |
| a Raspberry Pi | the same concepts, the adapter `raspberry_pi_firmware` as its bootloader, no `display` |
| the radio of a car | `hardware`, `startup` with an operating system of its own as the adapter of its kernel, `services`, `tuner`, no accounts |
| an operating system of its own | adapters of its own for the ports there are, and ports of its own where the concepts there are do not reach |
| Windows | the same concepts, filled by the adapters of the platform Windows |

## The concepts CymenixOS ships

### The rules of the tree

1. The tree is ordered by concepts, never by tools or themes. `gaming`, `ai` and `crypto` are no
   concepts of an operating system but collections of applications, so they dissolve and their
   parts go to the concepts they belong to.
2. A port exists only where the domain has a concept: something with more than one possible
   implementation, or something that is configured. A program without configuration is no port
   but an entry of `programs`.
3. A concept with a half on the machine and a half in an environment is two ports, and the port
   of the environment reads the `interface` of the port of the machine. Steam in the environment
   of alice requires i686 from the port `graphics` of the machine, and where it is missing, the
   error names what the operator of the machine has to provide. The machine provides the audio
   server with its realtime scheduling and its device rules, and every session starts its part
   of it as a service of its account.
4. A consumer flake may bring adapters of its own for the ports of CymenixOS, and ports of its
   own. The adapters of a community for systemd are written the same way.

### The machine

```
hardware        processor (amd, intel), graphics: map (amd, nvidia), audio_interfaces,
                input_devices, firmware_updates, printers, lighting
startup         Option: bootloader (grub_bios, grub_efi, grub_libreboot, limine),
                kernel (linux), initramfs, boot_signature
storage         disks, pools (gpt, zpool, raid), file_systems, encryption (luks),
                swap, persistence
services        service_manager (runit, openrc), log, device_manager, seat,
                time_synchronization, task_scheduler
network         network_manager, name_resolution, firewall, tunnels: map (wireguard),
                virtual_private_network (mullvad), remote_shell (openssh),
                service_discovery, bluetooth, remote_desktop_server (sunshine)
security        privilege_elevation, authentication, authorization, secrets (sops),
                smart_cards, trusted_platform_module, realtime_priority
virtualization  hypervisor (libvirt), container_engines: list (docker, podman), android
package_store   nix (daemon, caches), later sous
display         display_manager: Option, desktop_sessions: list
identity        host_name, locale, time_zone, console
accounts
```

`startup` is an `Option`, because a machine that a host starts, such as WSL or a container, has
neither bootloader nor kernel. An ISO is a machine whose disk has the adapter `optical_image`.
An air gapped machine has no network, and its `package_store` reads an exported closure.

### The environment

Every concept with a list has a place of its own for its default; the shell is exactly one.

```
shell (zsh) and shell_extensions (starship, zoxide, direnv, fzf)
terminal_emulators, text_editors, web_browsers, file_managers
desktop         session (hyprland, plasma, gnome), panel (quickshell, waybar), launcher,
                notifications, lock_screen, screenshots, cursor, theme (catppuccin), fonts
media, communication, organization, development (version_control, toolchains)
security        password_manager (bitwarden), key_agent (gpg), secrets, remote_shell_client
services        the services of the account (rclone, its part of the audio server)
programs        packages without configuration
files           raw files in the home, as a way out
```

## The start of a machine

The concepts of the start apply to every platform; what follows as Linux is the adapters of the
platform Linux.

### The firmware

`hardware.firmware` is a fact of the machine, such as `bios`, `uefi`, `libreboot` or
`raspberry_pi`, and never a choice. An adapter of the bootloader depends on it: `grub_bios`
requires `bios`, `grub_libreboot` requires `libreboot`, and `limine` takes `bios` and `uefi`. A
bootloader that does not fit the firmware is an error of the evaluation.

### The bootloader

The port has two operations with two costs.

| Operation | What it does | Cost |
|---|---|---|
| `boot_code` | installs the code of the bootloader on the disk or the ESP; empty for `grub_libreboot`, whose GRUB lives in the flash | migration |
| `boot_menu` | writes the menu from a list of `BootEntry`, as `grub.cfg` or `limine.conf` | activation |

Every generation yields its own `BootEntry`: its kernel, its initramfs, its command line and its
title. Which generations still exist is state on the disk, which only the transition reads; it
hands the list to `boot_menu`, and no script searches profiles.

### The kernel

The adapter `linux` receives its package and its parameters. Other ports contribute a
`KernelModule` or a `KernelSetting`, such as `ntsync`, `kvm-amd` or a value of sysctl.

### The initramfs

The ports that work early contribute typed `EarlyStep` values: the device manager its coldplug and
its modules, the encryption the unlock of its volumes, the pools their assembly, the file systems
the root and the mounts of the persistence. A step is a program with its arguments and the steps
it follows, so the knowledge of every tool stays in its adapter in Nix.

The adapter `cpio` packs the steps with an executor that knows no tool. The executor runs the
steps in their order, checks every result, keeps their time bounds, offers a shell on the console
when a step fails, and at its end runs `switch_root` into the generation and `exec` of the init
that the port `service_manager` names in its `interface`.

### The activation

The activation is a plan of steps that adapters contribute as well, run by the same executor as
the first stage of the service manager, `/etc/runit/1` for runit: `/etc`, the account database,
the wrappers for setuid and capabilities, and the conventions of nixpkgs that its packages expect
at fixed paths, `/run/opengl-driver`, `/run/opengl-driver-32`, `/run/wrappers/bin`, `/bin/sh` and
`/usr/bin/env`. These conventions stay until Sous replaces nixpkgs.

### The signature of the start

Secure Boot is the port `boot_signature`, with an adapter such as `unified_kernel_image` that
signs the kernel, the initramfs and the command line as one image.

### Two programs

The logic that runs on the machine is written in Rust and never in a shell or Perl, as two
programs below `crates/`, in the layers that "The layers" states, each built as a pure package.

| Program | What it does |
|---|---|
| the executor | runs a plan of steps, in the initramfs and in the activation |
| the command line `cymenixos` | `build`, `switch`, `boot`, `migrate` and `install`; compares the manifests and checks the cost of every change |

Neither knows a tool or systemd. Both run plans the adapters in Nix create.

## Storage

### A graph of nodes

Every kind of node is a port: `partition_table`, `encryption`, `volume_manager`, `pool` and
`file_system`. A node names its parents by their value and never by a text, so every layering is
expressible, including one CymenixOS does not know.

```nix
storage = let
  disks = map (id: adapters.disk.nvme { inherit id; }) [ "nvme-A" "nvme-B" "nvme-C" ];
  tables = map (disk: adapters.partition_table.gpt { inherit disk; partitions = {
    efi = { size = "1G"; }; boot = { size = "16G"; }; vault = {}; }; }) disks;
  vaults = map (table: adapters.encryption.luks2 { device = table.partitions.vault; unlock = unlock; }) tables;
in {
  pools.tank = adapters.pool.zfs { layout = zfs.raidz1 vaults; datasets = { root = "/"; home = "/home"; }; };
  volumes.boot = adapters.volume_manager.lvm { devices = map (t: t.partitions.boot) tables;
    volumes.boot = { size = "2G"; growth = { reserve = "1G"; step = "1G"; limit = "16G"; };
                     file_system = adapters.file_system.ext4 { mount_point = "/boot"; }; }; };
};
```

### A boot volume that never fills up

1. Every adapter of the bootloader states in its `interface` what it reads: `grub_efi` and
   `grub_libreboot` read ext4 on LVM, `limine` reads FAT alone. A `/boot` its bootloader cannot
   read is an error of the evaluation. The ESP stays small and contains only the core of GRUB.
2. Before a transition writes boot files, it computes the space they need. Boot files are named
   by their digest, so a kernel is on the volume once, however many generations use it. Where
   the space is short, the transition grows the volume by its rule `growth`, then removes the
   oldest generations that its rule `retention` does not keep, and refuses before it writes
   anything where the space is still short.
3. Between transitions, the adapter `lvm` contributes a service that grows the volume once its
   reserve is reached.

### Unlock

An encrypted volume states a policy of factors.

```nix
unlock = authentication.conjunction [
  (authentication.factor (adapters.authentication_factor.passphrase {}))
  (authentication.factor (adapters.authentication_factor.fido2 {credential = "...";}))
];
recovery = authentication.factor (adapters.authentication_factor.passphrase {slot = "recovery";});
```

The factors are adapters: `passphrase`, `fido2` through hmac-secret, `challenge_response` through
the second slot of a YubiKey, `openpgp_card`, `tpm2`, `network_bound` through tang, and
`key_file`. `conjunction`, `disjunction` and `threshold` are concepts of the domain. A policy the selected
adapters cannot realize is an error of the evaluation. No token plugin of systemd for cryptsetup
is used: the factor derives the key itself, such as from hmac-secret and a passphrase.

### Wake and unlock from afar

`hardware.network_interfaces.<name>.wake = [ wake.magic_packet ];` is set at the activation and
again before the machine powers off, since some cards reset it.

`startup.unlock_endpoint`, an `Option`, brings the early network, through `dhcp` or a static
address, an early remote shell, through `dropbear` or `tinyssh`, and the keys of every account
that has the grant `machine_authority.act` with `origin.network`. For a factor with a token, the initramfs sends its challenge over the session,
and `cymenixos unlock <machine>` on the client answers it with the token of its person and sends
the answer with the passphrase. No token has to be at the machine, and no key is stored there.
`cymenixos wake` and `cymenixos unlock` belong to the concept `remote_machines` of the
environment, with the host, the hardware address and the endpoint of each machine.

### The points of extension

Every point of extension is a public type: the ports, the adapters, `EarlyStep`,
`TransitionStep`, `Service`, the factors and the rules of growth. A kind of pool, a factor or a
rule of growth CymenixOS lacks is an adapter in the consumer flake, and CymenixOS stays as it is.

## Services

`Service` is a value object of the core: its program and arguments, its identity as a value, its
environment and working directory, the services it depends on as values, its `readiness` (`execution` for a service that is ready
once it runs, `notification` for a message over a file descriptor, or `probe` for a program that
probes it), its `restart` and
`reload`, its limits, capabilities and isolation, and where it logs. The adapter of the service
manager translates it: `runit` into a directory of `sv` with `chpst` and a `run` that waits for
its dependencies, `openrc` into a script of `init.d` with `depend()`. What an adapter cannot
realize, such as the activation through a socket under runit, is an error of the evaluation.
Tasks at fixed times go through the port `task_scheduler`.

## Accounts

A service brings its identity as a contribution. A uid is allocated once and kept in the state
of the machine, so it never changes. A password the configuration does not declare is state:
alice changes hers with `passwd`, and the next switch leaves it as it is.

## Sessions

`seat` has the adapter `seatd`, and `login` has `getty`, and `greetd` with a greeter.
`session_runtime` creates the runtime directory of an account, starts the tree of its services
at its first login, such as pipewire, the portals, rclone and its session bus, and stops it at
its last logout. `session_registry` knows which account is active and local at which seat; it
enforces `presence`, and answers polkit, udisks and NetworkManager. Its adapter is `elogind`
while it stays free of systemd. A package that links the session API of `libsystemd`, such as
polkit, may need a build against `libelogind`; the boot gate shows which.

## Permissions

Authority states who decides a configuration. A permission states what a principal may do while
the machine runs.

| Term | What it is |
|---|---|
| `Principal` | whoever acts: an `Account`, the `ServiceIdentity` of a service, or the authority of the machine |
| `Resource` | what is reached, with its `ResourceKind` and its `Owner`, the machine or an account |
| `Action` | a closed set for every `ResourceKind` |
| `Condition` | a specification, combined with `conjunction`, `disjunction` and `negation` |
| `Grant` | a principal, a resource, a set of actions and a condition |
| `Role` | a named bundle of grants an account is given; a group such as `wheel` is the translation of Linux alone |
| `Escalation` | the mark of an action that equals the authority of the machine, such as the socket of docker, a write to a raw disk or `uinput` |

| `ResourceKind` | Actions |
|---|---|
| `graphics`, `audio`, `camera`, `game_controller`, `smart_card`, `serial_port`, `kvm` | `use` |
| `removable_storage` | `mount`, `unmount`, `format` |
| `network_connections` | `observe`, `connect`, `configure` |
| `power` | `suspend`, `hibernate`, `reboot`, `power_off` |
| `time` | `observe`, `set` |
| `service_endpoint`, such as the hypervisor, the container engine or bluetooth | `use`, `administer` |
| `file_tree` | `read`, `write`, `execute` |
| `machine_authority` | `act`, to act with the authority of the machine |

| `Condition` | What it requires |
|---|---|
| `presence` | an active local session of the principal at a seat |
| `origin_seat`, `origin_network` | whether the principal acts from a seat of the machine or over the network |
| `authentication` | a confirmation through a policy of factors, the same factors as those of the unlock |
| `conjunction`, `disjunction`, `negation` | every, any, or none of the conditions it names |

```nix
desktop = permission.role "desktop" [
  (permission.grant resources.graphics ["use"] {})
  (permission.grant resources.audio ["use"] {condition = permission.condition.presence;})
  (permission.grant resources.game_controller ["use"] {condition = permission.condition.presence;})
  (permission.grant resources.removable_storage ["mount" "unmount"] {condition = permission.condition.presence;})
  (permission.grant resources.power ["suspend" "reboot" "power_off"] {condition = permission.condition.presence;})
];
administration = permission.role "administration" [
  (permission.grant resources.machine_authority ["act"] {
    condition = permission.condition.conjunction [
      permission.condition.origin_seat
      (permission.condition.authentication (authentication.conjunction [
        (authentication.factor (adapters.authentication_factor.passphrase {}))
        (authentication.factor (adapters.authentication_factor.fido2 {}))
      ]))
    ];
    acknowledgement = permission.acknowledgement.machine_authority;
  })
];
authorization.accounts = {
  clemens = {
    roles = [desktop administration];
    grants = [(permission.grant resources.container_engine ["administer"] {acknowledgement = permission.acknowledgement.machine_authority;})];
  };
  alice.roles = [desktop];
};
```

1. Only the owner of a resource grants it. The machine grants its devices, services and
   operations. alice grants her own trees, so she may let bob read `~/public`, and never grants
   anything of the machine.
2. A grant of an `Escalation` requires its `acknowledgement`. Whoever administers docker is root
   in effect, so such a grant without one is an error of the evaluation.
3. Every adapter of a service of the machine declares what its `ServiceIdentity` needs, such as
   `graphics.capture`, `uinput.create` and `network.listen` on its ports for Sunshine, and the
   operator acknowledges every escalation among them. What the services and programs of an
   account need is a subset of the grants of that account: Steam needs `game_controller.use`,
   and where the machine has not granted it, the error names that grant.
4. Nothing is weakened in silence. The platform Linux translates every grant through mechanisms,
   each an adapter: groups, device rules with mode and ACL, dynamic ACLs bound to `presence`,
   rules of polkit, `doas` or `sudo`, capabilities and wrappers, ACLs of files, nftables by uid
   and isolation through namespaces. A condition the selected mechanism cannot enforce, such as
   `presence` through a static group, is an error.
5. The manifest records every effective grant with its mechanism. `cymenixos rights alice` lists
   what alice may do and why, and `cymenixos rights --resource kvm` lists who may reach it.

Which accounts act with the authority of the machine is the grant `machine_authority.act` with
its conditions, so no list of administrators exists beside the grants.

## Transitions

A transition compares two manifests, checks the cost of every change, stops the services that
are gone, runs the steps of the activation, then starts the new services and restarts or
reloads the changed ones in the order of their dependencies. A rollback is the same transition
backwards.

Every managed path of `/etc` and of a home is recorded in the manifest. A transition replaces
these paths and no other. A managed path changed by hand, or a foreign file on a path that
becomes managed, makes the transition refuse and name the path, until the configuration
resolves it explicitly.

## Environments

An environment is a derivation of its own, with its profile, its files, the services of its
account and its manifest. An environment that belongs to alice is built by her through the nix
daemon and activated by her with `cymenixos switch`, into her own profile and the tree of her
services. An environment the machine declares is built with the machine and activated by root
with the rights of alice, never with its own, at the switch or at her next login.

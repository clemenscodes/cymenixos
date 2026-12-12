# Architecture

This page states how the module system of CymenixOS is built. `docs/ROADMAP.md` contains the
decisions of the owner it rests on.

## The layers

Every concept belongs to exactly one layer, and the layer of a file follows from what it declares.

| Layer | Where | What it contains |
|---|---|---|
| domain | `src/core`, and the declaration of every port of the tree of ports | the model: its values, its rules and its ports, without IO and without state |
| application | `src/application` | the use cases, each driving the domain through its ports and owning the order of its steps |
| infrastructure | `src/adapter`: the tree of ports with every adapter beneath its port, and the platforms below `src/adapter/platform` | the adapters that fill the ports, and the platforms, each a composition of adapters |
| presentation | the outputs of the flake and the programs below `crates` | what a person or a program reaches |

`src` contains the layers and nothing else: `core`, `application` and `adapter`. The crates of
Rust live below `crates` in the root of the repository, and every family of crates has the same
layers of its own.

The tree of ports is one tree, the directory `src/adapter`, since every adapter of a port is a
directory directly beneath it. A port is a directory at its key: the port at
`system.startup.bootloader` is the directory `src/adapter/system/startup/bootloader`, and its
adapter `grub_libreboot` is the directory `src/adapter/system/startup/bootloader/grub_libreboot`.
A directory names the directories beneath it, ports and adapters alike. The declaration of a port
is a record of the domain, whatever the directory around it, and it names its concept and nothing
of any tool. Every path of this page that starts with `system` or `flavors` is a path
below `src/adapter`, and a consumer keeps its own ports and adapters below the `src/adapter` of
its own repository.

An inner layer never names an outer one: the core and a port name no use case, no adapter and no
tool, and an adapter names only its port and the ports its port depends on, each by its value and
never by its key. So a change of the tree moves directories and keys, and no adapter changes.
Every tool is an adapter beneath its port, and a second tool for the same port is a second
adapter beside the first, so no caller changes. A family of crates below `crates` has the same
four layers: `core` contains a crate for every concept, `application` is one crate, every adapter
is a crate beneath the directory of its port, and every program is a crate below `presentation`.

## The core of the module system

### A port

A port is a record of the domain, declared in its directory below `src/adapter`. It names its
concept and nothing of any tool.

```nix
# src/adapter/flavors/startup/initramfs/default.nix
{
  core,
  ports,
}: let
  inherit (core.module_system) cardinality cost port structure type;
in
  port {
    adapters = cardinality.required;
    adapter_cost = cost.activation;
    dependencies = {kernel = type.adapter ports.flavors.startup.kernel;};
    settings = structure "initramfs settings" {
      modules = structure.list_field type.text;
    };
    interface = structure "initramfs interface" {archive = structure.field type.text {};};
  }
```

| Field | What it states |
|---|---|
| `adapters` | how many adapters the port takes, its `cardinality`: `required`, exactly one wherever the key above it is stated; `optional`, none or one, so a configuration without its node still evaluates; or `multiple`, any number side by side, each in an entry, with the noun of one entry, such as `cardinality.multiple "flavor"`; the key of the port follows from its directory and that noun, so `src/flavors` with `multiple "flavor"` is the key `flavors.(flavor)` |
| `collection` | the structure of the settings a configuration states beside the entries of a port of `multiple` adapters, such as `default_flavor` |
| `adapter_cost` | the cost of replacing one adapter of the port by another |
| `dependencies` | the ports whose interface an adapter of this port receives, each by its value and nested by the domain, such as `fonts.text` and `fonts.monospace`; below a placeholder, the node of the same entry, so the initramfs of the flavor `gaming` reads the kernel of the flavor `gaming` |
| `settings` | the settings of the port, which a configuration states in the node of the port, each with the cost of a change of its value |
| `interface` | what the port offers to the ports that depend on it |
| `reception` | `null`, or the `structure` of the contributions the port receives and their `presence`: `option` by default, with which a contribution to a port the configuration leaves out reaches nothing, or `requirement`, with which such a contribution is an error, so the port loses no contribution |
| `admission` | `null`, or a port without a placeholder and the name of a `setting` of it whose value is a map, so the port admits only the entries whose names are keys of that setting, as the preferences admit only the users that `system.users.accounts` names |
| `binding` | `null`, or a port with an entry and a `marker`, so every entry of this port states the nodes of the ports with that marker below that port, every field optional, bound with the node of every entry of that port, as the preferences of a user state the roles of every flavor |
| `markers` | the markers the port states, as a trait of Carte names its supertraits |

The general domain declares two markers, `authority.machine_marker` and
`authority.account_marker`, and a port states the one its places belong to; every port of the
tree belongs to the machine.

### An adapter

An adapter is a constructor in the directory beneath its port. Only an adapter knows its tool.

```nix
# src/adapter/system/startup/bootloader/grub_bios/default.nix
{
  core,
  ports,
  packages,
}: let
  inherit (core.module_system) adapter contribution structure type;
in
  adapter {
    port = ports.system.startup.bootloader;
    name = "grub_bios";
    settings = structure "grub_bios" {package = structure.field type.derivation {default = packages.grub2;};};
    receivers = [ports.flavors.startup.init];
    implementation = {
      node,
      settings,
      collection,
      entries,
      dependencies,
      contributions,
    }: {
      interface = {menu = "...";};
      contributions = [(contribution ports.flavors.startup.init {program = "...";})];
    };
  }
```

The settings of an adapter are its own, apart from those of its port. A configuration states the
settings of the port in the node and the settings of every adapter under its name in the key
`adapters` of the node, so a node keeps the settings of an adapter it does not select, and a
switch of the adapter keeps them. The ports an adapter contributes to are its `receivers`, and its
implementation receives the settings of its node, its own settings, the settings of the
collection, the names of the entries on the path of its node, such as `{flavor = "gaming";}`, the
interfaces of its dependencies, the contributions its port receives with the path of the
contributor of each, the manifest of its assembly,
which follows from the checked configuration and never from an interface. An implementation
yields its interface, its contributions, and the errors of
what its tool cannot realize, such as a policy that names a factor no entry states.

### A configuration

A configuration is an ordinary value that states values at the keys of the tree, in full with
dots or nested in sets. Every node of a port takes the settings of its port and two keys beside
them: `adapter`, the name of the adapter it selects among the adapters beneath its port, and
`adapters`, the settings of each adapter of the port under its name. A collection takes its
settings and its entries by their names.

```nix
{adapters}: {
  system = {
    startup.bootloader = {
      adapter = "grub_libreboot";
      menu.timeout = 3;
    };
    users = {
      adapter = "account_database";
      accounts.alice.groups = [ "wheel" ];
    };
  };
  flavors = {
    default_flavor = "desktop";
    desktop.startup = {
      kernel.adapter = "linux";
      init.adapter = "runit";
    };
    gaming.startup = {
      kernel.adapter = "cachyos";
      init.adapter = "runit";
    };
  };
}
```

A key with a placeholder takes the entries the configuration names, such as the flavors `desktop`
and `gaming` or the pools and partitions of the storage. An entry whose name is a setting of the
port of its block is an error, so no flavor is named `default_flavor`.

An adapter that no configuration selects is never evaluated. There is no global fixpoint, no
`config` that every module reads, and no `mkIf`, `mkForce`, `mkDefault`, priority or merge.

### The files of a configuration

A machine states its configuration in a directory whose tree is the tree of the keys. Every
directory has a `default.nix`, every file is a function of the flake of CymenixOS `cymenixos`, the
`system` of the platform and `self`, the flake of the machine, of which it names only what it uses,
such as `{ cymenixos, system, ... }`, and it yields the value of the one constructor of its place,
`cymenixos.lib.${system}.ports.<key>`, with its settings and its children, each a path to its
directory:

| Directory | What its `default.nix` states |
|---|---|
| the root | `cymenixos.lib.<system>.ports` with the roots `system`, `flavors` and `preferences` |
| a port | the settings of the port, its `adapter` and its `adapters`, and its children |
| a scope | its children |
| a port below a placeholder | the settings of the collection, such as `default_flavor`, and its entries by name |
| an entry | the settings of the port of the entry and its children |

The key of a constructor is the key of its node without its placeholders, such as
`cymenixos.lib.${system}.ports.flavors.startup.kernel` for `flavors.(flavor).startup.kernel`,
and the keys of an entry of `preferences` are those of the roles it states, such as
`cymenixos.lib.${system}.ports.preferences.applications.terminal`. A port below a placeholder
and its entries share the key, and the place of the file tells them apart:

```nix
{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors {
  default_flavor = "desktop";
  desktop = ./desktop;
}
```

```nix
{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.startup {
  kernel = ./kernel;
  initramfs = ./initramfs;
  init = ./init;
}
```

```nix
{ cymenixos, system, ... }:
cymenixos.lib.${system}.ports.flavors.startup.kernel {
  adapter = "linux";
  parameters = [ "mem_sleep_default=s2idle" ];
}
```

A file reaches the packages of the platform as `cymenixos.legacyPackages.<system>` and the concepts
of the core as `cymenixos.lib.<system>.core`, such as `authentication`.

A file that states `inclusion = false` keeps its settings and leaves its node out of the
configuration, with every node below it, as if the file named no such node, so a machine
switches an application off without deleting what it states for it. Where the port of that node is
`required`, the check of the configuration reports the node as absent.

`cymenixos.lib.<system>.configuration { directory; self; }` resolves the directory: it imports the `default.nix` of
the root and every child that is a path, the files of the source alone and never an output of a
build, and calls each with `cymenixos`, `system` and `self`, so a file names a file of its machine, such as the
encrypted file of its secrets, by a path relative to itself, and a file whose constructor is not
the one of its place, or a child that no constructor made, is an error that names the place, the
constructor that belongs there and the file. `cymenixos.lib.<system>.load` resolves the directory of
`directory` with `self` and assembles the
machine; with `extensions`, the directories of the ports and adapters of a consumer, it assembles
it with the tree of CymenixOS and those of the consumer, so a port of the consumer is a constructor
like every port of CymenixOS:

```nix
packages.${system}.nani = (cymenixos.lib.${system}.load {
  directory = ./machines/nani;
  inherit self;
  extensions = [ ./src/adapter ];
}).generation;
```

A machine flake states only the outputs Nix knows. Its generation is the package named after the
machine, `packages.<system>.<name>`, which `cymenixos switch` and `cymenixos boot` build, as the
person who runs them, from the flake of `FLAKE` and the host name, before only the transition runs
as root through `sudo`.

Every module of the tree, a port, an adapter or a part of one, takes the same `cymenixos`: the
module system (`port`, `adapter`, `contribution`, `structure`, `type` and the rest), the concepts
of the core (`process`, `permission`, `authentication` and the rest), `ports`, the tree of ports
an adapter names, `tree`, `packages`, the packages of the platform, and `linux`, the parts of the
platform Linux. A file of a configuration takes the flake instead, as stated above.

### How many adapters a node takes

Every port states in `adapters` how many adapters it takes, and a node selects them with its key
`adapter`.

| Cardinality | Adapters | Example |
|---|---|---|
| `required` | exactly one, no more and no fewer | `system.startup.bootloader` |
| `optional` | none or one, and the configuration evaluates without the node | `flavors.(flavor).network.protection.firewall` |
| `list` | any number side by side, `adapter` a list of their names | `preferences.(user).applications.browsers`, none or ten browsers |
| `multiple` | any number of entries, each a thing of its own with its name and one adapter | `flavors.(flavor)`, `system.storage.pools.(pool)`, `flavors.(flavor).network.tunnels.(tunnel)` |

A port takes a list of adapters wherever its tools can run side by side, such as the video editors
DaVinci Resolve and Kdenlive, two services of lighting or two hypervisors. Only where the domain
admits one at a time, such as the kernel, the bootloader, the init or the compositor of a desktop,
does a port take exactly one or none.

```nix
applications.browsers = {
  adapter = [ "brave" "firefox" ];
  default_browser = "brave";
  adapters.brave.profile = "work";
};
```

A node of a port of `list` selects its adapters by their names in `adapter` and keeps the settings
of each under `adapters.<name>`. Every adapter it selects is an instance of its own at
`<port>.adapters.<name>`, with the settings of the node, and a dependent that reads the port as a
`map` receives the interface of every adapter by its name. Where something can only be one of
them, such as the browser that opens a link, a setting of the port of the type `selection` names
one of the adapters the node selects, such as `default_browser`.

A placeholder such as `(flavor)` names entries: several things of the same kind, each with its
own name and identity, such as the flavors of a machine, its pools or its tunnels, never a choice of
tools. An entry selects its one adapter with `adapter`, and the same adapter may serve several
entries. Where the entries are alternatives, the port has a setting that names the default entry,
such as `default_flavor`, of a type that admits exactly the names of the entries.

### The assembly

The use case `assembly` runs five steps.

1. **Check.** Every value is checked against its structure: closed fields, defaults and types.
   Every node accepts only an adapter of its port, and every port states the marker of the
   machine.
2. **Order.** The ports are ordered by their dependencies. A cycle is an error that names it.
3. **Implement.** Every selected adapter receives the settings of its node, its own settings and
   the `interface` of every port its port depends on, never the internals of their adapters.
4. **Collect.** An adapter may return typed contributions, such as `Service`,
   `ConfigurationFile`, `DeviceRule`, `KernelModule`, `Program`, `AuthenticationRule` or
   `FirewallOpening`. Each goes to the port that receives it, and the adapter of that port
   translates it: `runit` turns a `Service` into a service directory. An adapter names the ports
   it contributes to as its `receivers`, so the build orders every contributor before its
   receiver, and a contributor that depends on its receiver is a cycle.
5. **Generation.** The result is a derivation that contains every flavor, each with its boot
   files, its system tree and its services, and the account database, and a manifest that
   records for every node its adapter, the digest of its settings, the cost of a change of its
   adapter and, apart for the settings of its port and those of its adapter, the cost of a change
   of every setting, so a setting of the adapter never hides one of the port of the same name. A
   transition compares two generations through their manifests.

### Errors and tests

An error names its path in the configuration, such as
`system.startup.bootloader.menu.timeout: expected an integer, found a text`.

The tests are evaluations in `checks` that build nothing. Every rule has a test, including the
values that must not be expressible: two bootloaders, a flavor named `default_flavor`, and a
default flavor that is not among the flavors.

## Three levels

### The module system

The module system knows no machine. It is the port, the adapter, the cardinality, the presence of a reception, the structure, the
field, the types of settings and of places, the contribution, the cost, the tree of ports, the
check of a configuration against that tree, the assembly and the manifest, as Carte knows no
domain.

### The general domain

The general domain applies to every machine.

| Term | What it is |
|---|---|
| `Machine` | hardware on which software runs |
| `Account` | whoever logs in on the machine; the radio of a car has none |
| `Authority` | the operator of the machine, `Authority::Machine`, or an account, `Authority::Account` |
| `Configuration` | a value with exactly one authority |

Whom the machine serves without an account, such as the clients of a web server, is a value of
its services and no `Account`.

A machine is the roots `system` and `flavors.(flavor)` of the tree of ports. `composition` checks
the authority of the tree: every port below `system` and `flavors` states the marker of the
machine. A configuration contains the keys it states and no other.

### Packages of concepts

A package of concepts, such as `startup`, `storage`, `services`, `network`, `display` or
`security`, is a scope of the tree of ports with the ports of its concepts below it. CymenixOS
ships the packages its machines need in its `src`, and a consumer may ship its own in the `src` of
its own repository, such as `tuner` or `can_bus` for the radio of a car, which the walk merges
into one tree.

No package of concepts is required: every key directly below `system` and below
`flavors.(flavor)` is an `Option` of the machine, so the radio of a car states no account and a
container no `startup`. Inside a package that a machine states, a port the tree marks `port` is
required, and a port it marks `Option` may be left out. Beyond that, a requirement arises from
the dependencies of an adapter alone: `runit` needs a filled port `startup.kernel` in its flavor
whose processes are those of POSIX, and a machine that leaves it empty is an error that names
both sides.

| Machine | What it states |
|---|---|
| amaru | `hardware`, `startup`, `storage`, `services`, `network`, `display`, `security`, `users` |
| a Raspberry Pi | the same concepts, the adapter `raspberry_pi_firmware` as its bootloader, no `display` |
| the radio of a car | `hardware`, `startup` with an operating system of its own as the adapter of its kernel, `services`, `tuner`, no accounts |
| an operating system of its own | adapters of its own for the ports there are, and ports of its own where the concepts there are do not reach |
| Windows | the same concepts, filled by the adapters of the platform Windows |

## The concepts CymenixOS ships

### The rules of the tree

1. The tree is ordered by concepts, never by tools or themes. `gaming`, `ai` and `crypto` are no
   concepts of an operating system but collections of applications, so they dissolve and their
   parts go to the concepts they belong to. A flavor such as `gaming` is an entry a configuration
   names below `flavors`, never a key of the tree.
2. A port exists only where the domain has a concept: something with more than one possible
   implementation, or something that is configured. A program without configuration is no port
   but an entry of `programs`.
3. An adapter knows no other adapter. It reaches another concept through the port of that concept
   alone, as a dependency, and the dependencies of the ports never form a cycle.
4. A consumer flake may bring adapters of its own for the ports of CymenixOS, and ports of its
   own. The adapters of a community for systemd are written the same way.

### The machine

A machine has two roots, divided by the lifecycle of what they contain. `system` contains what is
set up once and whose change needs a migration or a new installation, because it depends on the
real hardware or runs before the operating system: the disks, the bootloader, the storage and the
users. A flavor contains only what can be switched between two boots without risk, and
`flavors.(flavor)` names every flavor of the machine. A machine with a gaming configuration on the
CachyOS kernel has a flavor `gaming` beside its flavor `desktop`, and the person chooses it at
boot. A generation contains every flavor, the bootloader offers each of them, and it starts the
flavor that `default_flavor` names where nobody chooses.

Below a key directly beneath a root, a line marked `port` is a port the package requires, a line
marked `Option` is one it may leave out, a line marked `List` is one that takes a list of adapters
side by side, none as well as several, and a line without a mark is a scope, a key with no port of
its own. The names in parentheses are adapters, each a directory beneath its port.

```
system
  hardware
    disks                            port    every disk by its role and its serial number
    network_interfaces.(interface)   Option  every interface by its hardware address, with its wake
    processor                        port    (intel, amd)
    model                            List    the adapters a machine brings for its own hardware
    firmware
      platform                       port    (bios, uefi, libreboot, raspberry_pi)
  startup                                    none where a host starts the machine
    bootloader                       port    (grub_libreboot, grub_bios, grub_efi, limine, linux_unlocker)
    signature                        Option  (unified_kernel_image)
  storage                            port    (linux) the root by its pool, its partition and its file system
    pools.(pool)                     port    (gpt, mbr, iso9660) entire disks by their roles
      firmware                       Option  (bios, uefi, hybrid) the boot partitions of its disks
      partitions.(partition)         port    size, position, encryption, preservation
        filesystem                   Option  (btrfs, ext4, squashfs, vfat)
        subpool                      Option  (lvm, zfs)
          volumes.(volume)           port    size, encryption, growth
            filesystem               Option  (btrfs, ext4, vfat, zfs)
            subpool                          the recursion to the subpool, to any depth
    disks                            port    (image, optical_image, device)
    unlocking                        Option  (cryptsetup) the one policy of factors of the machine
      factors.(factor)               port    (passphrase, key_file, fido2)
      endpoint                       Option  (dropbear, tinyssh) the early remote shell of the unlock
    swap                             Option  (linux)
    persistence                      Option  (bind_mount)
    shares.(share)                   Option  (nine_p) a file system the host of a virtual machine shares
  users                              port    (account_database) every account of a person
flavors.(flavor)                     port    default_flavor in its collection, and no adapter
  startup
    kernel                           port    (linux, cachyos)
    initramfs                        port    (cpio) with the kernel modules it contains
    init                             port    (runit) process one and the supervision of services
  base
    hierarchy                        port    (linux) the file hierarchy, the generation of the flavor
    shells.(shell)                   Option  (zsh) the files of a login shell in /etc
    manual_pages                     Option  (man_db)
    userspace_file_systems           Option  (fuse)
    userland                         port    (busybox, gnu) the shell at /bin/sh and the basic tools
    logging                          port    (svlogd) where the services log, below /var/log
  hardware
    devices                          Option  (eudev)
    firmware
      devices                        Option  (linux_firmware)
      updates                        Option  (fwupd)
    processor
      frequency_scaling              Option  (auto_cpufreq, cpupower)
      thermal_management             Option  (thermald)
    graphics.(device)                Option  (mesa, nvidia)
    peripherals
      input
        remapping                    Option  (xremap)
        keyboards                    List    (wooting)
        pointers                     List    (openrazer)
      bus_bridges                    List    (ftdi)
      printing                       Option  (cups)
      scanning                       Option  (sane)
      audio_interfaces               List    (scarlett2)
      lighting                       List    (openrgb)
      removable_storage              Option  (udisks)
    radio
      bluetooth                      Option  (bluez)
  virtualization
    hardware                         List    (qemu)
    hypervisor                       List    (libvirt)
    containers.(engine)              Option  (docker, podman)
    android                          List    (waydroid)
  audio
    server                           Option  (pipewire)
    speech_synthesizer               Option  (speech_dispatcher)
  session
    login                            Option  (agetty, elogind) with the actions of a session
    seat                             Option  (seatd)
    account_services                 Option  (runit)
  services
    programs.(program)               Option  (plan) a program of the machine that runs as a service
    message_bus                      Option  (dbus)
    task_scheduler                   Option  (snooze)
  network
    connection                       Option  (networkmanager)
    names
      resolution                     Option  (openresolv)
      discovery                      Option  (avahi)
      block_lists                    Option  (stevenblack)
    protection
      firewall                       Option  (nftables)
    tunnels.(tunnel)                 Option  (wg_quick)
    virtual_private_network          Option  (mullvad)
    remote
      shell                          Option  (openssh)
      desktop                        Option  (sunshine)
    time
      synchronization                Option  (chrony)
  security
    authentication
      stack                          port    (linux_pam)
      methods.(method)               Option  (u2f, yubico)
      factors.(factor)               Option  the factors a grant names, no adapter
    authorization                    Option  (polkit)
    privilege_elevation              List    (sudo)
    secrets                          Option  (sops)
    tokens
      smart_card                     Option  (pcscd)
      hardware_token                 List    (yubikey)
    keyring                          Option  (gnome_keyring)
    certificate_authorities          Option  (cacert)
    trusted_platform_module          Option  (tpm2_tss)
    realtime_priority                Option  (rtkit)
  display
    manager                          Option  (sddm, greetd)
    sessions.(session)               Option  (hyprland)
    portals                          Option  (xdg_desktop_portal)
    settings                         Option  (dconf)
    fonts                            Option  (fontconfig)
  package_store                      Option  (nix)
  identity
    host_name                        port    (linux)
    locale                           Option  (glibc)
    time_zone                        Option  (tzdata)
    console                          Option  (kbd) its keyboard and its font
```

Beside the ports of the machine, a flavor has the roles of a person, each a port with the marker of
an account. The node of a role in a flavor is the value for every user, and the entry of a user in
`preferences.(user)` states what that user prefers, key by key below the same keys; the bound value
is one instance per user and flavor. A concern that spans every tool, such as the theme or the font
of code, is a role of its own that every role reads, and an exception of one tool is stated at its
role in the setting `appearance`.

```
flavors.(flavor)
  appearance
    theme                            Option  (catppuccin)
    cursor                           Option  (bibata)
    icons                            Option  (papirus)
    fonts                            Option  (fontconfig)
      text                           Option  (iosevka_nerd_font)
      monospace                      Option  (iosevka_nerd_font)
      symbols                        Option  (noto_color_emoji)
    toolkits.(toolkit)               Option  (gtk, qt)
  region                             Option  (glibc) the language, the formats and the time zone
  input
    keyboard                         Option  (xkb)
    pointer                          Option  (libinput)
  applications
    associations                     Option  (xdg_mime) the role that opens a type of media
    terminal                         List    (kitty) default_terminal names one
    browsers                         List    (brave, chromium, firefox) default_browser names one
    mail
      accounts.(account)             Option  default_account in its collection, no adapter
      synchronization                List    (isync)
      clients                        List    (neomutt, thunderbird)
    chat
      clients                        List    (discord, element, fractal, teams_for_linux, irssi,
                                             weechat)
    text
      editors                        List    (neovim, vscode, zed) default_editor names one
      viewer                         List    (bat) default_viewer names one
      search                         List    (ripgrep)
    documents
      viewer                         List    (zathura) default_viewer names one
      office                         List    (libreoffice) default_office names one
    images
      viewer                         List    (swayimg) default_viewer names one
      editor                         List    (gimp) default_editor names one
    media
      player                         List    (mpv) default_player names one
      music
        server                       List    (mpd)
        player                       List    (ncmpcpp) default_player names one
    files
      manager                        List    (yazi) default_manager names one
      directories                    Option  (xdg_user_dirs)
      remote_storage                 List    (rclone)
    network
      connections                    Option  (network_manager_applet)
    passwords                        List    (bitwarden)
    keys
      agent                          Option  (gnupg)
    secrets                          Option  (sops) the secrets of a person, decrypted at run time
    remote
      shell                          List    (openssh) the client with its hosts
    development
      version_control                Option  (git)
        clients                      List    (lazygit) default_client names one
        forges                       List    (gh)
      assistants                     List    (claude_code, codex, opencode)
    monitoring
      resources                      List    (btop)
    package_manager                  List    (nix) the packages a person installs
    dictation                        Option  (voxtype) the speech of a person turned into text
  session
    audio                            Option  (pipewire) the sound server of a person
    shell                            Option  (zsh) its login shell below /usr/bin is that of the person
      prompt                         Option  (starship)
      navigation                     List    (zoxide)
      selection                      List    (fzf)
      multiplexer                    List    (herdr)
      project_variables              Option  (direnv)
    desktop                          Option  (hyprland)
      panel                          List    (quickshell)
      notifications                  Option  (swaync)
      authentication                 Option  (polkit_kde_agent) the agent of the authorization
      lock
        screen                       Option  (hyprlock)
        idle                         Option  (hypridle)
      capture
        screenshots                  List    (grim)
        recording                    List    (obs)
        colors                       List    (hyprpicker)
preferences.(user)                           an entry only for a user that system.users names
```

`system.startup` is an `Option`, because a machine that a host starts, such as WSL or a
container, has neither bootloader nor kernel. An ISO is a machine whose `system.storage.disks` has
the adapter `optical_image`. An air gapped machine has no `network` in any flavor, and its
`package_store` reads an exported closure.

## The start of a machine

The concepts of the start apply to every platform; what follows as Linux is the adapters of the
platform Linux.

### The firmware

`system.hardware.firmware.platform` is a fact of the machine, such as `bios`, `uefi`, `libreboot` or
`raspberry_pi`, and never a choice. An adapter of the bootloader depends on it: `grub_bios`
requires `bios`, `grub_libreboot` requires `libreboot`, `grub_efi` requires `uefi`, and `limine`
takes `bios` and `uefi`, and `linux_unlocker` requires a firmware that starts a kernel of its own
flash, as Libreboot with its payload `unlocker`. A bootloader that does not fit the firmware is an
error of the evaluation.

A machine whose whole disk is encrypted has no plaintext bootloader on its disk: `linux_unlocker`
states a kernel and an initramfs as the `payload` of its interface, the flash puts them in place of
GRUB, and that unlocker asks the passphrase and the cards of the policy, mixes in the digest of the
flash where the policy names the factor `firmware`, opens the disk, reads the menu the transition
wrote onto the volume of the boot files and starts the chosen entry through kexec with the key
handed to its initramfs.

Which firmware can start a disk is a property of the disk, since only what is on the disk decides
it, and every machine decides itself whether its disk has an EFI system partition, as the owner
decided on 2026-12-11: no pool and no firmware adds a partition. A machine declares its EFI system
partition and its BIOS boot partition as ordinary partitions of a pool, with their position, size,
type of the partition table and, for the EFI system partition, its file system and mount point,
and the bootloader names the pool and the partition it fills: `grub_efi` its EFI system partition
and, for a disk that also starts through a BIOS, its BIOS boot partition, `grub_bios` its BIOS boot
partition, or its pool alone where its code lives in the gap of a disk of MBR, and `limine` either.
The bootloader writes the code of the BIOS into the partition it names, its tree onto the EFI
system partition it names on every disk of its pool, and a tree of its own below its boot files
where it needs one; every consumer of the EFI system partition, from the entries of the firmware to
the start of the system in memory, takes its mount point from that declaration. A partition the
bootloader names that the machine does not declare, one without the type of its kind, and boot
files on a format the bootloader cannot read are errors of the evaluation.

### The bootloader

The port has two operations with two costs.

| Operation | What it does | Cost |
|---|---|---|
| `boot_code` | installs the code of the bootloader on the disk or the ESP; empty for `grub_libreboot`, whose GRUB lives in the flash | migration |
| `boot_menu` | writes the menu from a list of `BootEntry`, as `grub.cfg` or `limine.conf` | activation |

Every flavor of every generation yields its own `BootEntry`: its kernel, its initramfs, its
command line and its title, so the menu offers every flavor of every generation that still exists,
and the default flavor of the newest generation starts where nobody chooses. Which generations
still exist is state on the disk, which only the transition reads; it hands the list to
`boot_menu`, and no script searches profiles.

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
that the port `startup.init` of its flavor names in its `interface`.

### The activation

The activation is a plan of steps that adapters contribute as well, run by the same executor as
the first stage of the init, `/etc/runit/1` for runit: `/etc`, the account database,
the programs with setuid and capabilities, and the hierarchy of the FHS. No path of NixOS exists
on the machine; a package of nixpkgs that has one compiled in is patched to the path of the FHS.

### The signature of the start

Secure Boot is the port `system.startup.signature`, with an adapter such as
`unified_kernel_image` that signs the kernel, the initramfs and the command line as one image.

### One program

The logic that runs on the machine is written in Rust and never in a shell or Perl, as one
program, the command line `cymenixos`, built as a pure package from the families below `crates/`,
in the layers that "The layers" states. There is no other command: every family is a request of
`cymenixos`.

| Request | What it does |
|---|---|
| `cymenixos plan <file>` | the executor, which follows a plan of steps, in the initramfs and in the activation; every plan file names `cymenixos plan` as its interpreter |
| `cymenixos kernel-log <program>` | the relay of the executor, which writes every line of the output of a program of a plan into the log of the kernel as one record at the level info |
| `cymenixos activate`, `boot`, `switch`, `roll-back`, `place`, `home` and `rights` | compare the manifests, check the cost of every change and place the generations of a machine and of a home |
| `cymenixos install`, `migrate` and `table` | install and migrate the storage |
| `cymenixos lighting` | the client of the lighting |

A copy of `cymenixos` whose last line names a program is the wrapper of capabilities: a program
started under another name than `cymenixos` hands its capabilities to the program its last line
names. No domain and no application knows systemd or names a tool: the executor runs plans the
adapters in Nix create, and the command line reaches a tool, such as `sfdisk`, only through an
adapter of one of its ports.

## The platform Linux

The flake offers only the outputs Nix knows. `lib.x86_64-linux` contains the functions of the
platform, built with the packages of the flake, and the core as `core`, and no package;
`packages.x86_64-linux.cymenixos` is the program `cymenixos`; and the packages of the flake, with
its overlays and the unfree packages it permits, are `legacyPackages.x86_64-linux`. A machine is a
flake of its own that calls `lib.x86_64-linux.machine` with its configuration and builds the
generation the result names, so a machine takes the same packages, overlays and permitted unfree
packages the platform is built with. A machine that brings ports or adapters of its own calls
`lib.x86_64-linux.extension [./src/adapter]` first, which merges its `src/adapter` into the
tree. A machine checks its own configuration in QEMU through `lib.x86_64-linux.emulation`,
the start of a machine in QEMU that the gates share, as
`src/adapter/platform/linux/emulation/README.md` states, and its
check states every value it changes for QEMU, such as the disk or the secrets.

### The file hierarchy

The platform Linux follows the Filesystem Hierarchy Standard 3.0 with `/usr` merged, as Arch and
Fedora do it. No path of NixOS exists on the machine.

| Path | What it is |
|---|---|
| `/bin`, `/sbin` | links to `usr/bin` |
| `/lib`, `/lib64` | links to `usr/lib` |
| `/usr/sbin`, `/usr/lib64` | links to `bin` and to `lib` |
| `/usr/bin`, `/usr/lib`, `/usr/lib32`, `/usr/libexec`, `/usr/share`, `/usr/include` | real directories; every entry of the programs of the generation is a link into the store, and every privileged program a real file |
| `/usr/local` | a real directory of root, which no switch touches |
| `/etc` | real files; every managed file is a copy that root can edit |
| `/home`, `/root`, `/opt`, `/srv`, `/mnt`, `/media` | real directories, state |
| `/var/lib`, `/var/cache`, `/var/log`, `/var/spool`, `/var/tmp`, `/var/empty` | real directories, state |
| `/var/run`, `/var/lock` | links to `/run` and to `/run/lock` |
| `/run`, `/tmp` | memory, empty at every start |

The programs of the generation are one environment of the store, built from the programs the
adapters contribute and the base of the FHS: bash, coreutils, util-linux, procps, sed, grep,
findutils, shadow and kmod. `/usr/lib/modules` contains the modules of the kernel of the
generation. `/usr/lib/locale/locale-archive` contains the locales.

`/lib64/ld-linux-x86-64.so.2` and `/usr/lib/libc.so.6` come from one glibc of their own, built
without the patch of nixpkgs that keeps the loader from reading `/etc/ld.so.cache`. The
activation runs its `ldconfig` over `/etc/ld.so.conf`, which names `/usr/lib` and
`/usr/local/lib`, so a binary built elsewhere finds its libraries as on Debian. The programs of
nixpkgs keep the loader in the store that their own path names.

### Managed entries

The generation states every managed path of the machine as an entry of one of four kinds.

| Kind | What the transition makes of it |
|---|---|
| `link` | a link to its target |
| `file` | a real copy of a file or a tree of the store, owned by root, with its mode and, where it names them, its capabilities |
| `directory` | a real directory with its mode, created where it is absent; its content is state, and it is never removed |
| `mirror` | a real directory that contains, for every entry of a directory of the store, a link to it; an entry the generation states below it replaces that link |

A switch replaces every managed path with the content of the new generation, completely and
whatever root changed by hand, and removes every link and every file that the new generation no
longer manages. It writes every file beside its path and renames it over the path, so no path is
ever half written.

### Privileged programs

A program that needs setuid, setgid or capabilities is an entry of the kind `file` with its
mode, at the path of the FHS where its package calls it: `unix_chkpwd` of `pam_unix` at
`/usr/bin/unix_chkpwd`, `polkit-agent-helper-1` at `/usr/lib/polkit-1/polkit-agent-helper-1`,
`sudo` at `/usr/bin/sudo`. The activation writes them anew at every start, so no store path ever
needs the bit.

### Packages patched to the FHS

A package of nixpkgs that has a path of NixOS compiled in is built for the platform Linux with
an override that names the path of the FHS. The platform hands the patched packages to its
adapters in place of the packages of nixpkgs, so an adapter never knows the difference.

| Package | Path of NixOS | Path of the FHS |
|---|---|---|
| `linux-pam` | `/run/wrappers/bin/unix_chkpwd` | `/usr/bin/unix_chkpwd` |
| `polkit` | `/run/current-system/sw/share`, `/run/wrappers/bin/polkit-agent-helper-1` | `/usr/share`, `/usr/lib/polkit-1/polkit-agent-helper-1` |
| `elogind` | `/run/current-system/sw/bin/halt`, `poweroff`, `reboot`, and its state below `/run/systemd` | `/usr/bin/halt`, `poweroff`, `reboot`, and its state below `/run/elogind` |
| `sudo` | `/run/current-system/sw/bin/nano`, `/run/wrappers/bin/sendmail` | `/usr/bin/nano`, `/usr/bin/sendmail` |
| `networkmanager` | `/run/current-system/firmware`, `/run/wrappers/bin/polkit-agent-helper-1` | `/usr/lib/firmware`, `/usr/lib/polkit-1/polkit-agent-helper-1` |
| `libvirt` | `/run/wrappers/bin/qemu-bridge-helper`, `/run/libvirt/nix-helpers/qemu-pr-helper`, `/run/libvirt/nix-emulators/libvirt_lxc`, `/run/libvirt/nix-emulators`, `/run/booted-system/kernel-modules/lib/modules` | `/usr/libexec/qemu-bridge-helper`, `/usr/bin/qemu-pr-helper`, `/usr/libexec/libvirt_lxc`, `/usr/bin`, `/usr/lib/modules` |
| `discord` | `/run/opengl-driver/lib` in its search path of libraries, `/run/opengl-driver/share`, and the environment of the FHS of nixpkgs around it | none in the search path, `/usr/share`, and no environment around it |

`kmod`, `util-linux`, `glibc` and `libglvnd` try paths of NixOS first and then the path of the
FHS, `/lib/modules`, `/usr/lib/locale/locale-archive` and `/usr/share/glvnd/egl_vendor.d`, so they
work unpatched on this hierarchy. A patch that removes the paths of NixOS from them belongs to
the second step of the departure from systemd, which builds the packages anew.

### The structures of the platform

The core states every concept without an operating system: an account by its name, the identity
of a service, a file the operator edits, a program with rights beyond those of its caller, the
login of an account by its shell, a secret, an application and how a resource is realized. The
platform Linux extends each in `src/adapter/platform/linux/structures` and hands them to every
declaration as `platform.structures`, so a port of the tree whose contributions state what Linux
makes of a concept names the structure of the platform:

| Concept | What Linux adds |
|---|---|
| `generation` | the mode of a configuration file, `0644`, of a directory, `0755`, and of a privileged program, `4755`, with its capabilities; the home, the shell, the identifier, the file of the password and the groups of an account; the home, `/var/empty`, and the groups of a service account; the memberships of groups; the sources and tables of the host names; the work of the activation that the hierarchy receives |
| `login` | the file of the password of an account |
| `secrets` | the mode of the file of a secret, `0400`, and the identity of the remote shell that decrypts it |
| `services` | the tag of the rules of devices through which the login hands them to the active session, and the messages of the bus of the system with the work of the bus |
| `applications` | the desktop entry of an application |
| `permission` | the realization of actions through a group, the messages of the bus or an elevation through a mechanism with its groups, exactly one of them, and the work of the authorization with it |

The platform also hands its declarations `platform.session_environment`, the one place that merges
the variables of the sessions for the hierarchy and for every home: two different values of a
single valued variable are a `contribution_collision` that names both
contributors, and a variable whose contributors state a `separator`, such as `:`, is a list they
join.

## Storage

### A tree of pools

The storage is a tree of ports. A pool is a set of entire disks with their partition table, named
by their roles and never by the path of a device, since the kernel names devices in the order it
finds them. A partition of a pool has a size and a position, and either a file system with its
mount point or a subpool, a pool inside the partition with volumes of its own, such as LVM or ZFS.
A pool with several disks gives every disk the same partitions, and the subpool of one partition
spans the partition of that name on every disk, so a raidz of ZFS across three disks is the
subpool of one partition. A file system of a partition of such a pool, such as the EFI system
partition, is written on every copy and mounted from the first, and the bootloader writes the same
content to each copy.

The adapter of a pool is its partition table: `gpt`, or `mbr` for a firmware that cannot start a
disk of GPT, which permits what MBR expresses, logical partitions from the fifth on and at most
2 TiB with sectors of 512 bytes, and nothing more. The partitions follow on the disk in the order
of their positions, after the partitions of the firmware. A size is an amount in powers of 1024,
such as `256M` or `4G`, or a share of the space the partitions before it leave, such as `50%`, and
`100%`, the default, takes the rest, after which no partition follows. The
command line `cymenixos` places every partition at a boundary of 1 MiB and refuses a disk too small for
its partitions, with the numbers. Every copy of a partition has an identifier of its own, from the
serial of its disk and the names of its pool and of the partition, so two disks never share one.

A partition of another system on a disk of the pool, such as Windows beside CymenixOS, states its
`preservation`, its identifier on the disk and its kind: the pool keeps its place, its size and
its content and puts its own partitions into the free space around it, and a foreign EFI system
partition replaces the one of the firmware, so both systems share it.

A partition with `encryption = "ciphertext"` is a volume of LUKS on its copy on every disk of its
pool, which the unlocking opens with the factors of its policy entered once, and its subpool or
its file system lives on the opened devices. So a pool of ZFS across three disks rests on three
volumes of LUKS and hides every byte, the names, sizes and properties of its datasets among them,
which the native encryption of ZFS would leave in plaintext, and every card of the owner unlocks
through a keyslot of its own. A backup of such a pool sends its datasets in plaintext through a
pipe or SSH into a dataset or a pool that encrypts them again where they land.

```nix
system.hardware.disks = {
  first.serial = "S6B0NL0W000001";
  second.serial = "S6B0NL0W000002";
  third.serial = "S6B0NL0W000003";
};
system.storage.pools.system = {
  adapter = "gpt";
  disks = ["first" "second" "third"];
  firmware.adapter = "uefi";
  partitions = {
    boot = {
      position = 1;
      size = "16G";
      subpool = {
        adapter = "lvm";
        volumes.boot = {
          size = "2G";
          growth = {reserve = "1G"; step = "1G"; limit = "16G";};
          filesystem = {
            adapter = "ext4";
            mount_point = "/boot";
          };
        };
      };
    };
    vault = {
      position = 2;
      encryption = "ciphertext";
      subpool = {
        adapter = "zfs";
        adapters.zfs.layout = "raidz1";
        volumes = {
          root.filesystem = {
            adapter = "zfs";
            adapters.zfs.lifetime = "start";
          };
          home.filesystem = {
            adapter = "zfs";
            mount_point = "/home";
          };
        };
      };
    };
  };
};
```

Every dataset of ZFS is a volume of its subpool, which creates it as `lvm` creates its volumes, and
its file system `zfs` mounts it, the root where `system.storage.root` names its volume.

A volume states what a partition states, as the owner decided on 2026-12-10: its `encryption`, and
below it a file system or a subpool, the port of the subpool again, nested to any depth. So one
group of LVM can follow the EFI system partition over the rest of the disk, with a volume `files`
of vfat at `/boot` and a volume `vault` that LUKS encrypts, with a pool of ZFS and its datasets
below it:

```nix
partitions.disk = {
  position = 1;
  subpool = {
    adapter = "lvm";
    name = "system";
    volumes = {
      files = {
        size = "4G";
        growth = {reserve = "1G"; step = "1G";};
        filesystem = {adapter = "vfat"; mount_point = "/boot";};
      };
      vault = {
        size = "80%";
        encryption = "ciphertext";
        growth = {reserve = "8G"; step = "8G";};
        subpool = {
          adapter = "zfs";
          name = "vault";
          volumes = {
            root.filesystem.adapter = "zfs";
            nix.filesystem = {adapter = "zfs"; mount_point = "/nix";};
            persist.filesystem = {adapter = "zfs"; mount_point = "/persist";};
          };
        };
      };
    };
  };
};
```

Every volume of a group where a volume grows states its size, since a volume without one takes
every free extent and leaves its sibling no room to grow, and the evaluation refuses it. A volume
without a size grows only alone in its group.

Every place of the storage, a partition or a volume, is named by the path of its names, such as
`system.disk.vault`, and the core decides what follows from it: the opened device of an encrypted
place, `/dev/mapper/system-disk-vault`, the step `subpool <place>` that activates a subpool, and
the step `volume <place>` after which the device of a volume exists. The pool hands its encrypted
partitions to the unlocking and a subpool its encrypted volumes, each with its device, so the
unlocking opens a place of any depth by the same policy. A subpool depends on no unlocking: it
follows the step the core names for the device below it. The root and the location of the
persistence name a volume of any depth by its innermost name, and a name that several volumes below
the partition share is an error. A dataset is no block device, so a volume of ZFS takes no
encryption, no subpool and no rule of growth. A dataset
of the `lifetime` `start` returns to its empty snapshot at every start, as a subvolume of `btrfs`
of that lifetime is created anew. Where `/boot` is a volume of its own, the bootloader states it
in `files.mount_point`, so GRUB reads its menu and the kernels from that volume, which its core
reads on LVM.

### A boot volume that never fills up

1. Every adapter of the bootloader states in its `interface` what it reads: `grub_efi` and
   `grub_libreboot` read ext4 on LVM, `limine` reads FAT alone. A `/boot` its bootloader cannot
   read is an error of the evaluation. The ESP stays small and contains only the core of GRUB.
2. Before a transition writes boot files, it computes the space they need. Boot files are named
   by their digest, so a kernel is on the volume once, however many generations use it. Where
   the space is short, the transition grows the volume by its rule `growth`, then removes the
   oldest generations that its rule `retention` does not keep, but never the generation before
   the new one, which still starts the machine where the write of the new one fails, and refuses
   before it writes anything where the space is still short.
3. Every layer states its growth: the volume `lvextend` within its group, the opening
   `cryptsetup resize`, a subpool of ZFS `zpool online -e`, and the file system `resize2fs`,
   `btrfs filesystem resize max`, or for vfat, which grows only while unmounted, an unmount,
   `fatresize` and a mount at the same mount point. The growth of a volume runs the chain of the
   layers above it in order, and its `limit` is optional, so a volume without one grows until its
   group is full. The top layer of the chain composes it, the file system of the volume or, where
   a subpool is above the volume, the storage, and contributes it to the bootloader and a service
   to the init of every flavor that grows the volume between transitions once its reserve is
   reached, the free space of its file system or of the subpool above it.

### Unlock

The port `system.storage.unlocking` states one policy of factors, which unlocks everything the
machine encrypts. Every factor is an entry of `system.storage.unlocking.factors.(factor)` with its
adapter, and the policy names the factors by their entries.

```nix
system.storage.unlocking = {
  adapter = "cryptsetup";
  factors = {
    phrase.adapter = "passphrase";
    token = {
      adapter = "fido2";
      adapters.fido2.credential = "...";
    };
    rescue = {
      adapter = "passphrase";
      adapters.passphrase.slot = "recovery";
    };
  };
  policy = authentication.conjunction [(authentication.factor "phrase") (authentication.factor "token")];
  recovery = authentication.factor "rescue";
};
```

The adapters of a factor are `passphrase`, `fido2` through hmac-secret, `challenge_response`
through the second slot of a YubiKey, `openpgp_card`, `tpm2`, `network_bound` through tang, and
`key_file`. A policy is a value of the general domain in `src/core`: `factor`, `conjunction`,
`disjunction` and `threshold`. A `factor` names its factor and nothing else, a `conjunction` and a
`disjunction` combine at least two policies, a `threshold` requires between 1 and the count of its
policies, and a factor a policy names that is no entry of its collection is an error
of the evaluation. An adapter is never a value inside a setting. A policy the selected adapters cannot realize is an error of the
evaluation. No token plugin of systemd for cryptsetup is used: the factor derives the key itself,
such as from hmac-secret and a passphrase.

### Wake and unlock from afar

`system.hardware.network_interfaces.<interface>.wake = [wake.magic_packet];` is set at the
activation and again before the machine powers off, since some cards reset it.

`system.storage.unlocking.endpoint`, an `Option`, brings the early network, through `dhcp` or a
static address, an early remote shell, through the adapters `dropbear` or `tinyssh`, and the keys
of every account
that has the grant `machine_authority.act` with `origin.network`. For a factor with a token, the
initramfs sends its challenge over the session, the relying party and the salt of every card, and
`cymenixos unlock <machine>` on the client asks its person for the passphrase, asks every plugged
card for its hmac-secret, and sends only the keys it derives, the SHA-256 of the passphrase, a
newline and the hmac-secret, so the passphrase never leaves the client, no token has to be at the
machine, and no key is stored there. `cymenixos wake` and `cymenixos unlock` name each machine by
its host, its hardware address and its endpoint.

The endpoint answers with the host key of the machine, the same key its SSH server uses, so a client
knows a machine once and checks it strictly before it sends a key. With the store
`trusted_platform_module`, no file of the initramfs and no partition in plaintext contains that
private key: every boot, switch and installation seals it in an index of NV of the TPM of the
machine for each entry of the menu, readable only by a policy of the PCRs 4 and 9 that the
bootloader predicts from its boot files and the event log of the firmware, never by the PCRs of
the running start. The initramfs reads it with a policy session; a start whose firmware, loader,
kernel, command line or initramfs differs from the prediction gets no key and starts no endpoint,
and no request accepts an unknown host key instead.

### Deploy from afar

`cymenixos deploy <host> --flake <flake>#<machine>` installs a machine over SSH from a client in
one request, as the owner decided on 2026-12-04. It builds the generation, its closure and its
system in memory, starts that system through kexec from the running machine, or continues in it
where a stick of `memory_stick` or an earlier deployment started it, sends the closure, installs,
and restarts. With `--cold-start` it starts the installed system from a cold start instead: the
system in memory, which arms the wake of the interfaces of the machine, powers off, and the
deployment waits until it stops answering and sends the magic packet to the hardware address of
each interface of `system.hardware.network_interfaces` that wakes by `magic_packet`, as
`cymenixos wake` does. Where the machine declares no such interface, `--cold-start` fails before the
installation, since nothing could wake the machine. Where the unlocking of the generation enrolls cards, it decrypts the passphrase from
the file of age the factor of the passphrase names with the PIV of a card of the person, which
`cymenixos seal` wrote once for the recipients of the cards, enrolls the relying party of the
machine on every plugged card, installs with the key of each card as a slot of its own, waits for
the endpoint after the restart, unlocks the machine and opens a shell there. The person types the
passphrase only at that unlock; every other step asks the card for its PIN and a touch, and every
request names whether the PIV or the FIDO2 of the card asks.

Every request that needs a card reaches the cards of the person on every machine, whichever machine
it runs on: the card plugged in here and every card a machine of the person forwards here race, a
file of age through PKCS#11 and the forwarded socket of p11-kit, a secret or a credential of FIDO2
through `cymenixos card` on that machine over SSH, each asking for its PIN on the machine of its
card. For a decryption and an unlock the first card that answers wins, since any one card opens
them. The enrollment of `deploy`, `enroll` and `admit` waits for every card on every machine,
asking the cards of one machine all at once, and takes the key of each, so every card that answers
opens the disks; a card that already keeps the credential of the relying party keeps it, so a
deployment that runs again derives the same keys. The enrollment compares the cards that answer with
the cards the factor `fido2` names by their fingerprints, the first 16 hexadecimal digits of the
SHA-256 of the hmac-secret of a card in base64: a named card that does not answer is named and
fails the request unless `--partial-cards` admits its absence, and a card that answers without a
name is printed with its fingerprint. `enroll` takes the named cards as `--card
<name>=<fingerprint>`.

The installation consents to overwrite every disk the declaration names; a layer that agrees with
the declaration stays, and an encryption no key of the installation opens is a contradiction it
encrypts anew. The provisioning decrypts the keys of the machine through the socket of pcscd of the
person, which the deployment forwards. The derived keys live in the memory of the client and of the
system in memory alone. The work tree of the flake on the client, with its `.git`, is copied to its
path on the machine through the persistence, and belongs to the account whose home contains it.
`cymenixos admit <host> --flake <flake>#<machine>` adds a card to an installed machine: it makes
the credential on every plugged card that keeps none, and `cymenixos accept` on the machine gives
every open volume a slot for each key that does not open it yet, once a key of an enrolled card
opens it.

### Install and migrate

The port `system.storage.disks` either writes images of the disks, through `image` and
`optical_image`, or declares the real disks, through `device`, which writes the storage of the
machine into its generation as `storage.json`: every disk by its role and serial, every pool with
the partition table of every disk and the layer of every partition, its encryption, its subpool
with the volumes and their file systems, or its file system with its mount points, the unlocking
with its key source, the layers below the root such as the swap, and the code of the bootloader.
Every layer names the programs its adapter of the module system writes for it: the `probe`, which
ends with one of five states, the same for every layer, present, absent, contradicting the
configuration, incomplete, or waiting for a migration its adapter can perform in place, and the
`creation`, the `growth`, the `migration`, the `shrinkage`, the `mount`, the `opening` and the
`closing`, each where the format has one.

The command line `cymenixos` reads that document and walks the layers from the disks down to the
mount points, in the bounded context of the storage of the family `transition`, built with the
building blocks of `crates/domain_driven_design`: the domain decides every step, the
`SettlementRule` from the state of the parent of a layer, the phase and the finding of its probe,
and driven ports reach the disks by their serials below `/dev/disk/by-id`, the partition tables
through `sfdisk`, the signatures through `blkid` and `lsblk`, the programs of the layers, and the
person at the terminal. The domain also lays out every partition table itself, at boundaries of 1
MiB, with amounts, shares, foreign partitions and the limits of MBR.

| Request | What it does |
|---|---|
| `cymenixos install --plan <generation>` | reports every layer as present, missing, incomplete, waiting for a migration, contradicting or locked, and changes nothing; it ends with 0 where every layer is there, 4 where one is missing, 7 where one waits for a migration and 5 where one contradicts |
| `cymenixos install <generation>` | creates every missing layer, completes every incomplete one, opens every layer and mounts every file system below `/mnt`, copies the closure of the generation into `/mnt/nix/store` and registers it, places the key of the unlocking at the source of its factor `key_file`, writes the boot files and the menu below `/mnt` and follows the plan `boot` inside that root, fills the boot partitions of every disk of the pool of the root, and unmounts and closes everything; a pending migration refuses it with 7 before anything changes |
| `cymenixos migrate <generation>` | where a layer waits for a migration, such as a partition that grows into the free space after it with the LUKS, the physical volume of LVM and the file system inside it, an ext4 that becomes btrfs through `btrfs-convert`, or a plaintext partition that becomes encrypted through `cryptsetup reencrypt`, shows the plan, asks the person at the terminal to type `yes`, or takes `--confirmation`, and performs every migration; without a terminal and without `--confirmation` it ends with 2 and changes nothing |
| `cymenixos migrate --plan <generation>` | the report of `install --plan` |
| `cymenixos table <description> <disk>` | writes the partition table of a description onto an empty disk or the file of an image, which the writer of an image runs, and refuses a disk that has any signature |

Every difference between the configuration and a disk has a class: a layer that is missing grows
the storage and `install` creates it, a layer that keeps its content while it changes is a
migration that only `migrate` performs, so no migration happens as a side effect, and a layer that
contradicts the configuration is destructive. **No adapter ever destroys data as a side effect.**
A contradiction stops `install` before anything changes, and the command line then names
everything on the disk, every partition with its size, its format and its label, and asks the
person to type the serial of the disk; only that typed serial, or `--overwrite <serial>` for a
script, overwrites exactly that disk, and every other disk stays untouched. Every creation of a
layer guards itself as well: where its device has its format already it does nothing, and where
it has anything else it refuses, so no format is ever forced past a signature.

`cymenixos boot` of a generation whose change costs a migration or an installation refuses it, with
the status 1, unless `storage.json` of that generation agrees with every layer on the disks, so a
machine never boots into a generation whose storage it does not have; `install` or `migrate` comes
first. A generation without `storage.json`, whose disks are images, has nothing to compare.

The README of the port `system.storage.disks` states how mdraid, ZFS, the challenge and response
of a YubiKey, smartd and the growth of the boot volume plug into the installation.

### The points of extension

Every point of extension is a public type: the ports, the adapters, `EarlyStep`,
`TransitionStep`, `Service`, the factors and the rules of growth. A kind of pool, a factor or a
rule of growth CymenixOS lacks is an adapter in the consumer flake, and CymenixOS stays as it is.

## Services

`Service` is a value object of the core: its program and arguments, its identity as a value, its
environment and working directory, the services it depends on as values, its `readiness` (`execution` for a service that is ready
once it runs, `notification` for a message over a file descriptor, or `probe` for a program that
probes it), its `restart` and
`reload`, its limits, capabilities and isolation, and where it logs. The adapter of the port
`startup.init` of a flavor, process one and the supervision of services, translates it: `runit` into a directory of `sv` with `chpst` and a `run` that waits for
its dependencies, `openrc` into a script of `init.d` with `depend()`. What an adapter cannot
realize, such as the activation through a socket under runit, is an error of the evaluation.
Tasks at fixed times go through the port `services.task_scheduler`.

## Accounts

A service brings its identity as a contribution. A uid is allocated once and kept in the state
of the machine, so it never changes. A password the configuration does not declare is state:
alice changes hers with `passwd`, and the next switch leaves it as it is.

## Sessions

In every flavor, `session.login` has `agetty` or `elogind`, and `display.manager` has `greetd`
with a greeter and `sddm`. `session.seat` has the adapter `seatd` in a flavor whose login is
`agetty`, which manages no seat; `elogind` manages the seats itself, so a seat beside it is an
error of the evaluation, since a flavor has one manager of its seats.
`session.account_services` creates the runtime directory of an account, starts the tree of its
services at its first login, such as pipewire, the portals, rclone and its session bus, and stops
it at its last logout.

The login states the actions of a session in its interface: `lock`, the program that locks the
session of its caller, and `suspension`, `shutdown` and `restart` of the machine, each the path of
a program in the store, or none. Every other port reaches them through a dependency on the login
alone, such as `sddm` for its halt and its reboot. `agetty` offers the logins at the consoles and
states no actions. `elogind` offers them as well, through agetty as a tool of its own, and knows
which account is active and local at which seat; it enforces `presence`, responds to polkit, udisks
and NetworkManager, and states the actions, each handing over to `loginctl`. CymenixOS uses it
while it stays free of systemd. It keeps its state below `/run/elogind`, and no `/run/systemd`
exists, so every program that reads that state links the `libelogind` of the platform: polkit,
`linux-pam`, `libseat` of `seatd` with the compositors built against it, `wireplumber` and
NetworkManager, as the README of the packages of the platform states with every program that does
without it.

The stack of authentication receives every factor and every participant by its kind and the
settings of its kind: a factor `u2f` or `yubico_otp`, a participant `keyring`,
`runtime_directory`, `session_environment` or `session_registration`. On Linux, every factor and
every participant whose kind is the tool of its contributor also names the module of PAM of that
tool, as the structures of the platform state, so `linux_pam` knows no tool of another adapter and
chooses only the arguments of every kind.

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
| `Escalation` | the mark of an action that equals the authority of the machine, such as the socket of docker, a write to a raw disk or the creation of an input device |

| `ResourceKind` | Actions |
|---|---|
| `audio`, `camera`, `game_controller`, `smart_card`, `serial_port`, `hardware_virtualization`, `trusted_platform_module`, `keyboard_configuration`, `pointer_configuration`, `bus_bridge`, `lighting_controller` | `use` |
| `input_devices` | `read`, an escalation, since it reads every keystroke |
| `graphics` | `use`, and `capture`, an escalation, since it reaches what every session of the machine shows |
| `input_device_creation` | `create`, an escalation, since an input device acts in every session |
| `inter_integrated_circuit_bus` | `use`, an escalation, since a write to the bus can damage the memory |
| `realtime_scheduling` | `use`, the realtime scheduling of the threads of a process |
| `network` | `listen` |
| `removable_storage` | `mount`, `unmount`, `format` |
| `network_connections` | `observe`, `connect`, `configure` |
| `power` | `suspend`, `hibernate`, `reboot`, `power_off` |
| `time` | `observe`, `set` |
| `service_endpoint`, such as the hypervisor, the container engine, bluetooth, the package store or the seat | `use`, `administer` |
| `file_tree` | `read`, `write`, `execute` |
| `machine_authority` | `act`, to act with the authority of the machine |

| `Condition` | What it requires |
|---|---|
| `presence` | an active local session of the principal at a seat |
| `origin_seat`, `origin_network` | whether the principal acts from a seat of the machine or over the network |
| `authentication` | a confirmation through a policy of factors, the same factors as those of the unlock |
| `conjunction`, `disjunction` | every or any of the conditions it names, at least two |
| `negation` | not the single condition it names |

A condition states nothing beside what its variant takes: `presence` and the origins state neither
conditions nor a policy, `authentication` its policy alone, and a combination its conditions and
no policy. Every other value is an error of the evaluation at the field that breaks it.

The node `security.authorization` of a flavor states the roles and the grants of every account,
and a condition of an authentication names the entries of
`flavors.(flavor).security.authentication.factors.(factor)`.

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
        (authentication.factor "phrase")
        (authentication.factor "token")
      ]))
    ];
    acknowledgement = permission.acknowledgement.machine_authority;
  })
];
security.authorization.accounts = {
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
   `graphics.capture`, `input_device_creation.create` and `network.listen` on its ports for Sunshine, and the
   operator acknowledges every escalation among them. What the services and programs of an
   account need is a subset of the grants of that account: Steam needs `game_controller.use`,
   and where the machine has not granted it, the error names that grant. A role states the needs
   of its account to `security.authorization` as a service states those of its identity, as
   contributions the authorization receives and never as a dependency of the role on it: the
   desktop needs `graphics.use`, and the authorization refuses a user whose grants lack it with an
   error that names the user, the role and the grant.
4. Nothing is weakened in silence. The platform Linux translates every grant through mechanisms,
   each an adapter: groups, device rules with mode and ACL, dynamic ACLs bound to `presence`,
   rules of polkit, `doas` or `sudo`, policies of the message bus for the messages a grant
   covers, capabilities and wrappers, ACLs of files, nftables by uid and isolation through
   namespaces. A condition the selected mechanism cannot enforce, such as
   `presence` through a static group, is an error.
5. The manifest records every effective grant with its mechanism. `cymenixos rights alice` lists
   what alice may do and why, and `cymenixos rights --resource hardware_virtualization` lists who may reach it.
6. `security.authorization` loses no contribution: a service or a role whose needs reach a flavor
   without an authorization is an error, so no escalation runs without the acknowledgement of the
   operator. A program that only requires the authorization, such as rtkit, contributes its
   actions to it instead of depending on it, so the roles that come after that program still reach
   the authorization without a cycle.

Which accounts act with the authority of the machine is the grant `machine_authority.act` with
its conditions, so no list of administrators exists beside the grants.

## Transitions

A transition compares two manifests, checks the cost of every change, stops the services that
are gone, runs the steps of the activation, then starts the new services and restarts or
reloads the changed ones in the order of their dependencies. A rollback is the same transition
backwards.

Every managed path of the machine and of a home is recorded in the manifest. A transition
replaces these paths and no other, completely, whatever a person changed in them by hand, and
removes the managed paths the new generation no longer states, as "Managed entries" states it.


### Homes

The environment of an account, the successor of home-manager, is either declared by the machine
or owned by the account, through the same ports: the entry of the account in `preferences.(user)`
and the roles of its flavor. Only who builds a generation of the home and who activates it differs.

| Home | Built by | Placed by |
|---|---|---|
| the home of the machine | the generation of the machine, at `homes/<name>` of every flavor | `cymenixos home activate` at every activation, with the rights of the account |
| a home of the account | `platform.account` from a configuration of the account, realised through the package store with the grant `package_store.use` | `cymenixos home switch` and `cymenixos home roll-back`, run by the account without privilege |

A configuration of an account has the authority of that account and states its own entry of
`preferences` alone, never a port of the machine and never the entry of another account. Its
entry replaces the entry of the machine whole, and the machine with it is assembled as the machine
is, so the roles and the checks are those of the machine. The home of the machine stays the
default: the activation of the machine places it only while the account runs no generation of its
own, and the account returns to it with a roll back past its first generation.

The state directory of the home, `.local/state/cymenixos`, keeps the profile of the homes of the
account in `homes`, each generation of the account a link the package store roots, and the link
`home` to the generation placed last. The variables of the sessions of an account come from that
generation alone: `/etc/profile` reads its file `environment` with the rights of the account, for
its login shells, greetd and the account services, and only where the account owns its home, so no process of
root ever reads a file an account can change, and the stack of authentication reads no home.

The services of the sessions of an account follow the same generation: the account services name
the directory of the services of every user in their interface, every generation of a home links
it as `services`, and the account services, running as the account, start the services of the generation
the account runs now, and those of `/etc/account-services/account/<user>` only while no generation of a
home is placed for the account yet.

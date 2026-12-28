# Roadmap

## Goal

CymenixOS describes whole systems through ports and adapters, without NixOS. A port is a concept
of a machine, such as the kernel, the bootloader or the service manager. An adapter is one
implementation of a port, such as `linux`, `grub` or `runit`. A machine names the adapters of
every location it declares, and a location that takes exactly one, such as the bootloader, takes no
second, so two bootloaders at once cannot be written down. Several adapters of one port may be
configured in full at the same time; only those a machine names are used. Only what a machine
declares is evaluated.

The design follows Carte, the language of Sous, so that the move to Sous later is mechanical:
a port is a `trait`, an adapter is a structure with its settings and an `impl` of that trait, and
a configuration selects an adapter by stating a value of its structure where `dyn` of the trait
is expected. How many adapters a port takes is the type of the location that expects it, as in Carte:

| Location | Adapters | Example |
|---|---|---|
| `dyn Port` | exactly one | the bootloader of a machine, its service manager |
| `Option<dyn Port>` | none or one | the display manager of a server |
| `[dyn Port]` | any number | the text editors of a user |
| `{name: dyn Port}` | any number, each under its name, the same adapter more than once | the WireGuard tunnels of a machine |

Where several adapters of one port live side by side and something can only be one, such as the
editor in `EDITOR` or the program that opens a type of file, that one is a location of its own that
names one of them.

## The domain

The domain is a machine, its hardware and the software that runs on it, so that its users can
do things with it, or set it up to do things for its users or its operators. A consumer may
describe a Raspberry Pi, the radio of a car, a device of the internet of things, Windows or an
operating system entirely of their own. Every one of them must be expressible.

## Requirements

What the finished product does, each as it applies to the finished product.

- (owner, 2026-11-29) The ports allow much flexibility, and every point where a machine needs
  something new is open to an adapter or a port of its consumer. NixOS lacks the cases below, and
  its module system is closed so far that a consumer cannot even add them.
- (owner, 2026-11-29) Several disks form one pool: the three NVMe disks of 8 TB of amaru form one
  ZFS pool.
- (owner, 2026-11-29) The boot partition never fills up: it lives in a volume of LVM that grows,
  so a switch never fails for want of space on it.
- (owner, 2026-11-29) A machine wakes over the network (Wake on LAN) and is unlocked remotely,
  while its LUKS volumes are bound to a hardware token, such as a YubiKey or a Nitrokey, together
  with a passphrase, or to FIDO2.

## Approach

Every milestone is finished once its gate passes.

| Milestone | Content | Gate |
|---|---|---|
| M1 | the module system: port, adapter, structure, types, contributions, the use case `assembly`, manifest | evaluations, including every value that must not be expressible |
| M2 | the general domain and the permissions: machine, account, authority, environment, grants, roles | evaluations |
| M3 | a machine in QEMU: `grub_bios`, `linux`, `cpio` with the executor, `runit`, `eudev`, `getty`, accounts | `boot`: `login:` on the serial console within its bound |
| M4 | transitions in the machine: switch, rollback, costs, `/etc` without drift | `transition`: generation 1 to 2 with its services restarted, and back to 1 |
| M5 | the base of a desktop in the machine: seatd, turnstile, elogind, dbus, polkit, pipewire, greetd, Hyprland | `session`: Hyprland runs for alice, polkit and `presence` take effect |
| M6 | environments, the successor of home-manager, declared by the machine or owned by the account | `environment`: alice switches her environment without privilege |
| M7 | storage: ZFS raidz1 over LUKS on three virtual disks, `/boot` on LVM with growth, the unlock from afar | `storage`: start and unlock in the machine, and `/boot` grows instead of filling up |
| M8 | oro and nani | the machine starts and works, with NixOS still in its menu |
| M9 | nexo, then amaru with its new ZFS pool, installed through `cymenixos install` | as M8 |

Once the last machine has moved, the tree `modules/` goes, and the consumer flakes move from
`nixosModules` to the new output.

Three gates enforce the decisions. `systemd` refuses every process of systemd in the running
machine and every unit in a generation. `core` refuses every file below `src/core/` that names
`pkgs` or `packages`, since the core receives `{ core }` alone. Every consumer flake evaluates and
builds its machine.

A new generation is installed beside NixOS, both on one `/nix/store`. The menu of CymenixOS has a
submenu that loads the saved `grub.cfg` of NixOS through `configfile`, so a generation that fails
leaves NixOS one entry away, and a migration removes what is left of NixOS once the machine runs
well.

## Machines

Every machine is a flake of its own that consumes CymenixOS and sets its own settings.

| Machine | What it is |
|---|---|
| amaru | the main rig, AMD processor, the kernel `vanix` |
| nexo | the laptop |
| oro | the second rig, Intel processor and AMD graphics; the first to move, with nani |
| nani | the laptop with Libreboot, whose GRUB payload only reads `grub.cfg`; the first to move, with oro |

## Decided by the owner

- (owner, 2026-11-29) The whole repository, its own options and the options of NixOS it uses,
  leaves NixOS for a module system of its own built from ports and adapters. The legacy of NixOS
  goes with it: the boot, the initrd, the activation and the Perl around GRUB. Systems serve
  several users.
- (owner, 2026-11-29) A concept of the system is a port, and its implementation is chosen by
  naming its adapter. No module is switched on by `enable = true`; only what a machine declares
  is evaluated.
- (owner, 2026-11-29) systemd leaves completely. The core that declares the ports knows no
  application and no tool, neither systemd nor runit nor any other, only the concepts of an
  operating system: the kernel with the adapter `linux`, the bootloader with the adapter `grub`,
  the service manager with the adapters `openrc` or `runit`. CymenixOS ships no adapter for
  systemd and supports none. Anyone may write one against the ports, maintained by its community.
- (owner, 2026-11-29) Where the domain allows it, a port takes several adapters at once: a user
  runs the text editors `zed`, `vscode` and `neovim` side by side, each for its own use. Where the
  domain forbids it, the port takes exactly one: a machine has one bootloader. The domain of the
  port decides this, never the machine that fills it.
- (owner, 2026-11-29) The rewrite stays on Nix and nixpkgs and leaves NixOS alone: no
  `lib.evalModules`, no `nixos/modules`, no modules of home-manager, and no input that is itself a
  module of NixOS (disko, sops-nix, impermanence, catppuccin, nixvirt, NixOS-WSL, plasma-manager).
  Sous later builds its own binary cache and leaves nixpkgs and its cache as well.
- (owner, 2026-11-29) systemd leaves in two steps. First, no process, unit or concept of systemd
  runs on the system, while packages of nixpkgs may still contain `libsystemd` and `libudev`, unused.
  Then, as a project of its own, the packages are built without systemd. The adapters receive
  their packages as inputs, so the second step changes no port.
- (owner, 2026-11-29) The environment of a user is either declared by the machine or belongs to
  the user, through the same ports; only who builds and who activates it differs.
- (owner, 2026-11-29) Every configuration belongs to a user, and the configuration of the system
  belongs to the user root. No other user decides anything for root: alice cannot choose the
  bootloader, while she runs catppuccin and vscode and bob runs plain neovim. Refined the same
  day: that root administers the machine is knowledge of Linux, not of the core, as the next
  entry states.
- (owner, 2026-11-29) The core knows no operating system. Sous aims to be a language that
  describes and configures machines on macOS, Windows, Linux, BSD and any later system, so every
  concept of the core applies to each of them, and how a system realizes it, such as root as the
  administrator on Linux, lives in the adapters of that system.
- (owner, 2026-11-29) The core knows `Machine`, `Account`, `Authority`, `Environment` and
  `Configuration`. A configuration has exactly one authority: `Authority::Machine` reaches the
  ports of the machine and declares the accounts, `Authority::Account` reaches only the
  environment of its account. Which accounts act with the authority of the machine is a value of
  the configuration of the machine. An operating system is a platform, a composition of adapters
  that translate the concepts of the core at its edge, and an adapter names the ports it depends
  on. Which authority the acting process has is answered by a driven port, whose adapter for
  Linux reads the effective uid. CymenixOS builds the platform Linux first.
- (owner, 2026-11-29) The module system is built from plain values and functions after the model
  of Carte. A port is a record, an adapter a constructor, and a configuration an ordinary value
  that calls the constructors it selects, so only what it calls is evaluated. There is no global
  fixpoint, no `config` every module reads, no `mkIf`, `mkForce`, `mkDefault`, priority or merge.
  An adapter receives the ports its port depends on as arguments, and what NixOS merges silently
  today becomes typed contributions an adapter returns and the application collects for the port
  they are meant for.
- (owner, 2026-11-29) The domain is a machine, its hardware and the software that runs on it, so
  that its users can do things with it, or set it up to do things for its users or its
  operators. A Raspberry Pi, the radio of a car, a device of the internet of things, Windows and
  an operating system entirely of its own must all be expressible.
- (owner, 2026-11-29) `elogind` is an adapter of the port `session_registry`. CymenixOS uses it
  as long as it is not coupled to systemd. The package of nixpkgs, `elogind` 255.27 as of
  2026-11-29, builds against `eudev` and links no library of systemd; its paths for halt,
  poweroff and reboot point into `/run/current-system` of NixOS, so the adapter sets its own.
- (owner, 2026-11-29) Many packages of nixpkgs are cut to NixOS and coupled to the assumptions of
  its running system. Wherever that shows, the package is fixed by an override with a patch, or,
  cleaner, by a recipe of its own.
- (owner, 2026-11-29) The way of the migration and its gates are as "Approach" states them, and
  `runit` is the first service manager. The first machines to move are oro and nani, revived on
  2026-11-28 as the machines to test on.
- (owner, 2026-11-29) The rules of Sous bind the new tree: its first rule, `docs/STYLE.md` with
  its section "Every language", the documents directly in `docs` as the only binding ones, the
  decisions with their dates, the design for the finished product, and its gates wherever they
  fit. The tree `modules/` is exempt until it goes.
- (owner, 2026-11-29) The executor and the command line live in CymenixOS, below `crates/` after
  `docs/ARCHITECTURE.md` of Sous, and move to Sous later. No Nix enters Sous: CymenixOS is the
  proof that the concept of Sous works.
- (owner, 2026-11-29) CymenixOS assumes no path of Sous. Sous need not be on the machine, and every
  document, gate and program of CymenixOS works the same without it. The rules of Sous that the
  entries above name are stated in `docs/STYLE.md` and `docs/ARCHITECTURE.md` of CymenixOS, and
  the list of refused words is its own `nix/flake/checks/word/refused_forms.txt`.
- (owner, 2026-11-29) The platform Linux follows the full Filesystem Hierarchy Standard 3.0,
  with `/usr` merged as Arch and Fedora do it: `/bin`, `/sbin`, `/lib` and `/lib64` point into
  `/usr`, `/usr/bin`, `/usr/lib` and `/usr/share` contain the programs and libraries of the
  generation, and `/lib64/ld-linux-x86-64.so.2` is the loader, so a binary built elsewhere and a
  script that starts with `#!/bin/bash` run as on Debian. `/home`, `/root`, `/opt`, `/srv`,
  `/mnt`, `/media` and `/var` with `lib`, `cache`, `log`, `spool` and `tmp` exist on every
  machine.
- (owner, 2026-11-29) Every file of configuration and of state outside `/nix/store` is a real
  file that root can edit, never a link into the store. A switch replaces every file it manages
  with the content of the new generation, completely, whatever root changed by hand, and removes
  every file the new generation no longer manages. The entries of `/usr` remain links into the
  store, since a distribution of the FHS does not edit `/usr` either.
- (owner, 2026-11-29) CymenixOS provides no path of NixOS: no `/run/current-system`,
  `/run/booted-system`, `/run/opengl-driver`, `/run/wrappers` and no `/etc/static`. A package of
  nixpkgs that has such a path compiled in is built with an override and a patch, or a recipe of
  its own, so that it reads the path of the FHS instead.
- (owner, 2026-11-29) Every rule of `docs/STYLE.md` binds literally, universally and everywhere,
  whatever section states it. Nothing is ever laid flat: every directory, port, name of a port,
  setting, namespace of the adapters and configuration is nested by its domain, and the module API
  of the old tree is the least the new tree reaches.
- (owner, 2026-11-29) The form of the plugins of igris, which the owner approved for its chain of
  the start, binds the tree of ports. A port is a directory at its key, and its adapters are the
  directories directly beneath it, in one tree. Ports nest below ports, and a placeholder takes the
  entries a configuration names, as `system.storage.pools.(pool).partitions.(partition)`. A node
  states the settings of its port, selects one adapter with `adapter`, and retains the settings of
  every adapter under its name in `adapters`. An adapter names its port by its value, never by its
  key. A disk is named by its role and its serial number, never by the path of a device.
- (owner, 2026-11-29) A machine has two roots, `system` and `flavors.(flavor)`. `system` contains
  what is set up once and whose change needs a migration or a new installation, a flavor what can
  be switched between two boots without risk. A gaming configuration with the CachyOS kernel is
  the flavor `gaming`, which the person chooses at boot. A generation contains every flavor, and
  the bootloader offers each of them.
- (owner, 2026-11-29) The tree of ports that "The machine" of `docs/ARCHITECTURE.md` states is
  accepted for now.
- (owner, 2026-11-29) The directory is `src`, and new code is written there alone.
- (owner, 2026-11-29) CymenixOS builds Brave itself, since nixpkgs removed it. Its derivation is
  the part `brave` of the adapter `chromium`, and the setting `distribution` of that adapter,
  `chromium` or `brave`, chooses the package instead of a guess at the name of the package.
- (owner, 2026-11-30) The port of direnv is `environment.shell.project_variables`.
- (owner, 2026-11-30) The general domain and the packages of concepts stay directly in
  `src/core`.
- (owner, 2026-11-30) The port `system.hardware.firmware.platform` exists now with the adapter
  `libreboot`; `grub_libreboot` depends on it and requires Libreboot, and the gates state it.
- (owner, 2026-11-30) `core.authority.machine` and `core.authority.account` stay.
- (owner, 2026-11-30) The recommendations to retain the suspension of `hypridle` through
  `loginctl` until an environment receives interfaces of its machine, and to postpone the rest of
  the format of PAM in `core.security` until a design of the stack of authentication, are not
  accepted.
- (owner, 2026-11-30) `grub_bios` is built now, as the second adapter of
  `system.startup.bootloader`, with a firmware adapter `bios` and a gate of its own in QEMU.
- (owner, 2026-11-30) The root `environment` of the tree was never approved. In the approved
  concept of igris, an environment is only the configuration of the variables of an environment.
- (owner, 2026-11-30) The login is the port `flavors.(flavor).session.login`, and the actions of a
  session go through it. An adapter never knows another adapter; ports may be dependencies, never
  in a cycle.
- (owner, 2026-11-30) The port `session.registry` was never approved. elogind is an adapter of the
  port `flavors.(flavor).session.login`.
- (owner, 2026-11-30) Igris is deprecated and legacy. Its documents apply only to what this
  repository does not document explicitly.
- (owner, 2026-11-30) `root` is knowledge of an adapter and never appears in the domain.
- (owner, 2026-12-02) A file of a configuration fills one port, and the tree of its files is the
  tree of the ports. Every file states which API it fills, and every level of the tree has its own
  `default.nix`; a file that is a bare set of settings, whose meaning only its path tells, is no
  configuration. A port retains the settings of every adapter under `adapters.<name>`. The scattered
  arguments `platform`, `core`, `configuration_tree` and a loader that hands each file what its
  signature names are no API: a configuration and every module of the tree take one argument,
  `cymenixos`, and a consumer writes its own ports and adapters in the same form as CymenixOS.
- (owner, 2026-12-03) Every output line is a terse log line, as `docs/STYLE.md` states under
  "Output": the name of what prints it, the event in a few words, numbers with their units, and
  `error:` before an error. A line that narrates, such as "which cost an activation" or "after the
  start of QEMU", is no output.
- (owner, 2026-12-03) There is one command, `cymenixos`, and no program whose name joins it with a
  hyphen: the executor is `cymenixos plan`, the client of the lighting `cymenixos lighting`, and
  the wrapper of capabilities a copy of `cymenixos`.
- (owner, 2026-12-03) The storage follows `docs/design/storage.md` of igris: the firmware of a pool
  adds its boot partitions, sizes are amounts or shares, foreign partitions are retained, MBR is a
  pool, and every difference has its class, with migrations in situ.
- (owner, 2026-12-03) Every adapter, each one, protects against the loss of data. Overwriting is
  something a person wants and says, never a side effect.
- (owner, 2026-12-03) There is one command line, `cymenixos`.
- (owner, 2026-12-03) The storage is rebuilt with domain driven design and hexagonal
  architecture, after the model of `rust-harness-template`.
- (owner, 2026-12-04) A switch overwrites what it finds at the paths it declares; whoever wants
  something retained across a switch declares it. NixOS beside CymenixOS is only the fallback of a
  failed deployment.
- (owner, 2026-12-04) amaru moves to CymenixOS with the storage of the issues #253 and #254 of the
  earlier igris, and nani is the real machine it is tested on; the code serves one disk as well
  as three.
- (owner, 2026-12-04) A deployment over SSH kexecs into a system in memory, the method of
  nixos-anywhere, and brings the disks into the format the machine declares; no USB stick is
  needed to deploy or to rescue a start.
- (owner, 2026-12-04) A machine of Libreboot has a system of rescue with SSH and its
  initramfs in its flash. Access to it is always encrypted and only the owner's: his YubiKeys and
  Nitrokeys, each enrolled alike, a password of the superuser of GRUB, and the flash protected
  against writing.
- (owner, 2026-12-04) With the SSH of the initramfs and the rescue in the flash, NixOS as the
  fallback goes completely.
- (owner, 2026-12-04) ZFS is built on LUKS, the most secure and the most professional way, and the
  backups of the root land in an encrypted dataset on the existing raidz2 pool `storage`.
- (owner, 2026-12-04) The deployment is the request `cymenixos deploy` of the family `transition`,
  beside `install` and `migrate`. Its system in memory admits root over SSH through dropbear,
  with keys alone, as nixos-anywhere does.
- (owner, 2026-12-04) The flash of a machine is the port `system.hardware.firmware.flash` beside
  `platform`, with the adapter `coreboot`, whose settings `rescue`, `signature`, `menu` and
  `protection` state the system of rescue, the keys of the cards, the password of the superuser
  of GRUB and the protection of the flash. Its writer makes the new image from a saved one.
- (owner, 2026-12-04) A disk opens only with the passphrase and the touch of a card together:
  the passphrase alone opens nothing, not even at the console, and a card alone opens nothing.
  The unlock is possible fully from afar, after a wake over the network, through SSH into the
  initramfs, where the passphrase is typed and the card of the owner at the client answers the
  challenge with a touch; at the machine, the card plugged into it does. No key of a disk is
  in a file of the machine.
- (owner, 2026-12-05) systemd leaves CymenixOS completely: after a deployment and a collection of
  the garbage, no derivation of systemd, active or passive, exists on the disk of a machine, and
  NixOS leaves every machine that moved to CymenixOS.
- (owner, 2026-12-05) A flake has only the outputs Nix knows. `lib` contains functions and the core,
  never a package; the program `cymenixos` is `packages.<system>.cymenixos`. "run" is no noun of
  any identifier.
- (owner, 2026-12-05) A machine flake is a pure consumer: everything that is not the machine
  itself, such as the image of a deployment, the start in QEMU or the signature of its boot files
  in a check, belongs to CymenixOS, and every file of a machine flake takes the input `cymenixos`
  alone.
- (owner, 2026-12-05) A file of a configuration takes the flake `cymenixos` alone and uses the one
  constructor of its location, `cymenixos.lib.<system>.ports.<key>`. There are no collections. Every
  directory has a `default.nix`, which names its children and entries as paths; the resolution
  follows those paths alone, reads no directory and builds nothing to evaluate.
- (owner, 2026-12-05) A port declares how many adapters it takes: a required port exactly one, an
  optional port none or one and still evaluates without one, and a port that admits several takes
  any number side by side, such as the browsers of a person, none or ten.
- (owner, 2026-12-06) A file of a machine flake and a file of a configuration take `cymenixos`,
  `system` and `self`, the flake of the machine, and name with `...` only what they use. The flake
  names its system once and hands all three on, and the resolution calls every file of a
  configuration with them, so no file of a machine spells out its system, such as
  `cymenixos.lib.${system}.ports`.
- (owner, 2026-12-07) The first key of a machine comes from the YubiKey: provisioning a machine
  anew, such as nani, oro or amaru, needs only the YubiKey inserted, and no key is ever copied by
  hand. An install never depends on state saved from `/persist` and restored: "wer von /persist
  abhängt für nen install hat keinen install". Everything a machine needs comes from its
  declaration. The keys of a machine, the key of age that decrypts its secrets and its host keys,
  are stored as files of age in its repository, encrypted for the keys of age in the slots of PIV
  of the cards, so every card yields the same keys; the install decrypts them with the inserted
  card, its PIN and a touch, and writes them.
- (owner, 2026-12-07) The nixpkgs that the flake of CymenixOS locks is the revision the machines
  lock and hand to it through `follows`, so the gates test the kernel and the packages the
  machines run, Linux 6.18.58 as of this date.
- (owner, 2026-12-07) A keyboard with its own tools, such as Wooting with Wootility and
  wootswitch, is an adapter of `flavors.(flavor).hardware.peripherals.input.keyboards`, and a
  pointer with its own driver, such as Razer through openrazer, an adapter of
  `flavors.(flavor).hardware.peripherals.input.pointers`. A bridge of the universal serial bus to
  SPI, I2C and JTAG, such as FTDI, is an adapter of
  `flavors.(flavor).hardware.peripherals.bus_bridges`. Dictation, such as voxtype, is an adapter of
  `preferences.(user).applications.dictation`.
- (owner, 2026-12-08) Easy Anti-Cheat Linux v2, which Epic describes in "Awesome Gaming on Linux
  Without Cheating", comes to the machines that play protected games, such as oro, in a boot entry
  of its own. Until a signing key of CymenixOS is on the list of well-known keys of Epic, that
  entry boots the kernel `linux-cachyos-eac` of CachyOS, signed by the CachyOS EAC CA, and its
  signed modules, fetched as fixed-output derivations, and shim, signed by the Microsoft UEFI CA,
  starts a GRUB signed by a well-known key for it, never systemd-boot. systemd stays banned: the
  anti-cheat service of Epic runs without systemd or not at all. oro is deployed first, and the
  entry follows by a switch.
- (owner, 2026-12-09) The gates start one virtual machine per firmware and one per disk:
  "eine vm pro firmware", "und eine vm pro disk. alles andere was software ist läuft in einem
  einzigen großen check." Each of these machines starts exactly once: "eine vm. ein boot."
- (owner, 2026-12-10) The start for Easy Anti-Cheat uses no Microsoft key and no part of systemd:
  "such weiter, grub ohne ms", "wie oft muss ich noch systemd verbannen bis du raffst was ein
  systemd bann heißt?". GRUB stays the boot manager of every flavor. EAC refuses a start that GRUB,
  signed with the keys of the owner, authenticates, and a GRUB that a distribution signs refuses
  every kernel without shim, so the firmware starts the kernel of CachyOS, signed by the CachyOS EAC
  CA, itself, through an entry of its own, which the setting `firmware_entry` of the kernel of the
  flavor states, and `cymenixos next` chooses that entry for the next start. The service of Epic
  runs under the init of the flavor, at `flavors.(flavor).applications.games.anti_cheat`.
- (owner, 2026-12-10) A port takes several adapters unless the domain admits only one: "video
  editor kanns mehrere geben. davinci resolve und kdenlive zusammen konfliktieren nicht",
  "allgemein sind deine ports oft unnötig restriktiv. es gibt nur selten fälle wo man wirklich nur
  einen port haben kann, wie zb desktop compositor oder bootloader oder kernel". Every port whose
  tools coexist takes a list of adapters, before amaru moves, in the form the owner stated: "ne,
  browsers.brave gibts nicht. browsers.adapter = brave und browsers.adapters.brave.<settings>",
  with several as a list, `adapter = [ "brave" "firefox" ]`, never an entry per adapter: "es ging
  mir darum dass man einfach schreint schedulers.adapters.(adapter) statt (scheduleradapter)". A
  placeholder such as `(flavor)` is no choice of adapters: "(<name>) bedeutet dass der eintrag
  mehrere gleichwertige dinge mit dem selben typ erlaubt. das sind doch keine adapter?". A port
  whose tool can only run once on a system retains one adapter: "scheduler kann doch nir sinnvoll
  einzeln aufm system sein", and so do the network of a virtual private network, the
  host of a remote desktop and the certificate authorities.
- (owner, 2026-12-10) Brave is an adapter of its own beside `chromium`: "ich hätte brave als
  eigenen adapter gesehen". This replaces the setting `distribution` of the adapter `chromium` that
  the entry of 2026-11-29 names; CymenixOS still builds Brave itself.
- (owner, 2026-12-10) The activation of the service of Easy Anti-Cheat and the library of three
  functions it loads as `libsystemd.so.0` are written in Rust, in a repository of their own,
  `runit-socket-activation`: "könnte man den systemd teil auch in rust schreiben?", "unsafe is ok
  dafür", "bitte eigenes repo dafür". CymenixOS builds it as an ordinary derivation, never as an
  input of its flake, and the adapter states it in a setting a configuration overrides: "input
  lieber nicht, lieber normale derivation und option im adapter die overridavle is". The crate of
  that library admits `unsafe` at its boundary to C, and no other crate does.
- (owner, 2026-12-11) A machine never again ends unreachable after a start, as oro did when its
  sealed host key did not open on the start of `eac` through the firmware: "ich weiß was nicht
  passieren soll nämlich die scheiße wie gerade". Every installation reaches its default flavor
  without a hand on the machine: "den deklarativen robusten fix der jedes neu installierte system
  direkt sauber korrekt ohne irgendwelche handgriffe installiert".
- (owner, 2026-12-11) Storage assumes no firmware partition. Every machine decides itself whether it
  has an EFI system partition: "obs ne esp gibt entscheidet jede maschine selbst". A machine
  declares its EFI system partition and its BIOS boot partition as ordinary partitions of a pool,
  with position, size, file system and mount point, and every partition states its type of the
  partition table, never a kind derived from a name or a mount point: "nix kind. keine
  assumptions.", "alles explizit". The bootloader names the pool and the partition it fills.
- (owner, 2026-12-11) Every card of FIDO2 that opens the disks of a machine is named in its
  declaration: "ja benannte karten". The factor `fido2` declares `cards.<name>.fingerprint`, the
  first 16 hexadecimal digits of the SHA-256 of the hmac-secret of that card for the relying party
  and the salt of the factor. `cymenixos deploy`, `enroll` and `admit` compare the cards that answer
  their collection with the named cards: a named card that does not answer is named and fails the
  request unless `--partial-cards` admits it, and a card that answers without a name is printed
  with its fingerprint. `enroll`, which reads no declaration, takes the named cards as
  `--card <name>=<fingerprint>`. Without named cards nothing is compared, and every card that
  answers is printed with its fingerprint, so the first enrollment names the cards.
- (owner, 2026-12-12) A laptop encrypts its whole disk and never unlocks from afar: "ich wollte
  nanis disk immer komplett verschlüsseln und dann als faktor noch nen rom integrity hash check
  einbauen. nani soll weiterhin passphrase + card benötigen für disk unlock. kein remote unlock,
  nani is ein laptop." Its disk has no table of partitions, the unlocker in its flash opens it
  with the passphrase, a card and the hash of the flash, and its boot files are a dataset of ZFS
  on a volume of LVM that grows up to the whole disk: "das maximum sollte theoretisch 100% der
  disksize sein."
- (owner, 2026-12-13) The rescue of a machine whose flash contains the unlocker is the shell of the
  unlocker, which it offers only once the passphrase and a card opened the disk, so a broken boot
  file system is repaired without a stick.
- (owner, 2026-12-13) Every secret is encrypted for the cards alone, never for a key of a machine:
  "nur karten, aber remote unlock geht trotzdem durch forwarded karte". A machine that starts
  from afar decrypts its secrets with a card forwarded to it. The start decrypts every secret
  once, in the same session as the unlock of the disk and with the card that unlocks it, into
  memory alone, and a switch decrypts with the card of the person.
- (owner, 2026-12-13) The theme reaches every tool by default, and every tool overrides it for
  itself: "by default alles folgen, und jedes tool erlaubt ja tool lokale overrides durch adapter
  settings".
- (owner, 2026-12-13) A port may be optional, and an adapter that depends on an optional port still
  states that the port is required for it, as a dependency of its own, or, where it contributes
  to that port and a dependency would be a cycle, through the requirement of the reception of
  that port, never through a dependency the port declares for it:
  "ein port darf optional sein. von einem optionalen port abhängige adapter müssen trotzdem sagen
  können dass der port für sie required ist".
- (owner, 2026-12-13) The only required ports are those a minimal system that a person can reach
  needs: the bootloader, the kernel, the initramfs and the init. Every other port is optional, every
  adapter of every port is removable and replaceable without complications, the system stays
  consistent, and no port notices that another port changed its adapter: "die einzigen required
  ports müssten die sein, die man braucht, um bis zu einem interagierbaren minimalen system zu
  kommen. also boot, kernel, initramfs, init system".
- (owner, 2026-12-13) A port defines the interface of its concept, and an adapter yields nothing
  but the interface of its own port: "ein port definiert sein interface für das konzept. adapter
  tragen nichts bei ausser das verdammte interface des ports." What an adapter needs at run time has
  exactly one form, the ports it depends on and their interfaces: "was ein adapter zur laufzeit
  braucht hat genau eine ausdrucksform. ports." So no adapter contributes to another port, and no
  adapter knows a step, a plan or any other detail of another adapter: "dass adapter hier interne
  details von anderen adaptern kennen wtf". The owner approved neither plans nor steps: "ich hab
  weder plan noch sonst was approved. auch diese steps nicht."
- (owner, 2026-12-13) The platform is a port like every other, and its adapter `linux` wires the
  selected adapters into a running Linux: "das macht der linux adapter". Replacing it with an
  adapter for Windows or macOS retains everything else working, and that adapter wires the adapters
  for Windows into a running Windows: "wenn man den adapter linux mit dem windows oder mac adapter
  ersetzt muss das alles weiter funktionieren. der verdrahtet dann die windows adapter zu nem
  laufenden windows". So no port builds a hierarchy and no port knows the FHS or Linux: "ports
  machen bestimmt keine hierarchie. ports kennen kein FHS und auch kein linux". The port
  `flavors.(flavor).base.hierarchy` goes: "hierarchie fliegt raus".
- (owner, 2026-12-13) An adapter may be built for another adapter, but only explicitly, as
  `age_nitrokey` is built for age with a Nitrokey: "es ist in ordnung adapter zu schreiben die für
  andere adapter gedacht sind, aber das muss explizit sein". An adapter that is not explicitly built
  for the platform adapter `linux` works with every adapter of the platform port: "wenn man nicht
  direkt für einen linux adapter baut, muss der adapter für jeden beliebigen plattform port
  funktionieren".
- (owner, 2026-12-13) The platform, its location in the tree and the way the machine is composed
  follow igris: "so wie igris das regelt". The port of the kernel states the interface of the
  system every program is built for as a value, such as `Linux`, an adapter whose program depends
  on the kernel states the interfaces it supports, and a kernel whose interface a selected adapter
  does not support is an error at that adapter, as `docs/plans/ports.md` of igris states with the
  approval of 2026-10-13. The machine is composed by pull: every port depends on the ports it
  needs and reads their interfaces, and nothing is contributed. Plans, steps and the executor
  `cymenixos plan` leave entirely: "weg".
- (owner, 2026-12-14) A setting that switches something on or off is a boolean, never an
  enumeration of `presence` and `absence`, `acceptance` and `refusal` or any other pair of a yes and
  a no of one thing; a value meaning nothing, such as `omission`, is never a value of an
  enumeration, whose field is an option that is `null` then; and a structure that may be left out
  is an option whose absence is `null`, never a field `presence`. An initramfs is a concept of the
  start of every machine, not knowledge of Linux, so a port may name it.
- (owner, 2026-12-14) An encrypted file lives beside the setting that uses it, never flat in a
  directory of secrets, of identities or of the unlocking that every user reaches with a relative
  path deep back: the setting that needs a secret states its encrypted file, such as
  `password = ./password.age`, and the adapter of that setting offers the secret to the adapter of
  the secrets, which writes it.
- (owner, 2026-12-14) There is no person in the domain, only accounts: "person is garkein
  etablierter begriff. ich kenne nur accounts." A human logs in with an account, a service runs
  as a service account, and a card belongs to the owner of the machine.
- (owner, 2026-12-14) An adapter that needs a secret either declares a hard dependency on the
  port of the secrets, whose adapter decrypts it, or takes plain text: "entweder man erklärt die
  harte abhängigkeit an secrets oder man übergibt klartext". A secret offered without that
  dependency, which nothing must decrypt, is neither and wrong.
- (owner, 2026-12-14) A partition states no role: "keine rolle". The adapter of the pool reads
  from the bootloader which partitions it needs as the system partition of EFI or for the boot of
  a BIOS and writes their type there; every other partition contains data. Reading a channel orders
  no instances, so such a pull is no cycle.
- (owner, 2026-12-14) Everything a machine needs at run time is in the FHS, and what is in the
  store is irrelevant: "es is scheiß egal was im store liegt weil alles was zur laufzeit relevant
  ist im FHS liegen muss", and "wenn man zur laufzeit den [store] aushängt muss das system davon
  nichts mitbekommen weil alles im fhs liegt". A message names a thing by its location in the FHS or
  by its name, never by a path of the store. "arch oder ubuntu nennen auch nichts im store."
- (owner, 2026-12-14) Everything in the FHS is writable, and the system behaves like every normal
  Linux of the FHS: "alles was im fhs liegt ist auch schreibbar. das system verhält sich wie jedes
  normale fhs linux. der einzige schreibschutz is das permission system. kein readonly mount".
- (owner, 2026-12-14) The start of a machine asks for its passphrase and one touch of a card,
  nothing else: "der unlock is passphrase + touch. keine pin. ein einziger touch." No PIN is
  asked at a start, and the secrets of the machine open without a further touch of a card.
- (owner, 2026-12-14) An installation never sends the whole system through memory: "schlimm
  is, dass 26GB übertragen werden und in den ram muss. wenn der installer minimal ist kann der ins
  ram, dann schreibt er die disks. wenn die disks geschrieben sind mountet er sie und zieht dann
  von da direkt auf die frische disk den rest und führt dort die install fort". The same is true of
  a local installation from a stick: "dann muss alles auf den stick passen. oder man sagt, das
  hier is das minimal closure das auf den stick passt und der rest wird nach den disks dann auf
  den disks mit netz gebaut."
- (owner, 2026-12-14) A machine has one address in a network it reaches by cable and by wifi
  alike. The fixed address belongs to the machine in that network: it is on the cable while a
  cable is connected, and on the wifi otherwise, and the wifi connects only while no cable is
  connected.
- (owner, 2026-12-15) A deployment never depends on the firmware, and the unlocker in the flash
  never depends on the disk: "der deploy kann nicht von der firmware abhängen", "der unlocker darf
  nicht von der platte abhänggen." A flash that is protected against writing opens every later
  installation, so the unlocker contains only what is its own, the public keys of the cards and the
  tools, and finds the encrypted disk, its layers and its signed menu by itself.
- (owner, 2026-12-15) A machine without an endpoint is still deployed from afar, and only the
  unlock after the restart happens at the machine: "remote unlock brauch ich nicht, aber remote
  deploy schon".
- (owner, 2026-12-15) The store is the source of the declared state and nothing else; between two
  switches every file in the hierarchy may be changed like in every Linux of the FHS, and a switch
  writes the bytes of its source again, without a backup: "nach und vor switch darf die deployte
  version beliebig mutiert werden, so wie in jedem normalen FHS linux. das erlaubt dass nutzer
  allgemeine linux install scripts bei sich laufen lassen können (sudo make install zb)", and
  "ändert jemand etwas an den dateien schreibt der switch wieder die quellbytes, ohne backup". A
  link inside the hierarchy is allowed only where it points to a real, writable file: "innerhalb
  von FHS dürfen links liegen, zb. /bin nach /usr/bin oder andersrum. aber nur wenn der link auf
  die schreibbare datei zeigt".
- (owner, 2026-12-15) The hierarchy is a normal FHS: "einfach normales FHS". Every package retains a
  directory of its own below `/usr/lib`, named by a digest, its name and its version, since the
  digest tells patched builds apart: "der hash is wichtig für patches. es sollte aber ein content
  addressed hash sein, in den lizenz, name, version und inhalt einfließen". The digest is SHA-256
  over the licenses, the name, the version and the tree of the content, shortened to 160 bits:
  "160 bit sind immernoch kollisionssicher. das is ok".
- (owner, 2026-12-15) An activation knows no ailment of an older one: "eine aktivierung kennt keine
  altkrankheiten". A fix of a mistake that an older generation left on a machine is no part of
  the activation.
- (owner, 2026-12-15) The switch of the machine is the switch of every home, and an account
  switches no home of its own: "was für home? cymenixos switch is automatisch home". No profile of
  Nix retains a generation: "wir nutzen keine profiles. das is verbotener verbannter nixos garbage".
- (owner, 2026-12-19) Nothing depends on `/nix`: "nichts darf an /nix hängen."
- (owner, 2026-12-19) A generation is the whole declared state of one flavor: "eine generation ist
  der vollständig deklarative zustand eines flavors." Every flavor has generations of its own,
  "jeder flavor hat generations", and nothing else exists: "es gibt flavors. und generationen.
  sonst nichts." No profile retains a generation: "es gibt keine profile".

## Open

- The licenses of a package are missing from its digest. They belong to it, as the owner decided
  on 2026-12-15, and stay out for now: "für cymenixos lassen wir mal die lizenzen erstmal weg. das
  aber als klares todo. sie gehören eigentlich dazu". `nix path-info` states no license, so the
  generation has to state the licenses of every package of its closure.

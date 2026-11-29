# Roadmap

## Goal

CymenixOS describes whole systems through ports and adapters, without NixOS. A port is a concept
of a machine, such as the kernel, the bootloader or the service manager. An adapter is one
implementation of a port, such as `linux`, `grub` or `runit`. A machine names the adapters of
every place it declares, and a place that takes exactly one, such as the bootloader, takes no
second, so two bootloaders at once cannot be written down. Several adapters of one port may be
configured in full at the same time; only those a machine names are used. Only what a machine
declares is evaluated.

The design follows Carte, the language of Sous, so that the move to Sous later is mechanical:
a port is a `trait`, an adapter is a structure with its settings and an `impl` of that trait, and
a configuration selects an adapter by stating a value of its structure where `dyn` of the trait
is expected. How many adapters a port takes is the type of the place that expects it, as in Carte:

| Place | Adapters | Example |
|---|---|---|
| `dyn Port` | exactly one | the bootloader of a machine, its service manager |
| `Option<dyn Port>` | none or one | the display manager of a server |
| `[dyn Port]` | any number | the text editors of a user |
| `{name: dyn Port}` | any number, each under its name, the same adapter more than once | the WireGuard tunnels of a machine |

Where several adapters of one port live side by side and something can only be one, such as the
editor in `EDITOR` or the program that opens a type of file, that one is a place of its own that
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
machine and every unit in a generation. `core` refuses every file below `core/` that names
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
  Linux reads the effective uid. The tree follows `docs/ARCHITECTURE.md` of Sous: `core`,
  `application`, `adapter/<port>/<tool>` and the platforms as compositions. CymenixOS builds the
  platform Linux first.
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

## Open

- Q1. M3 is built with the adapter `grub_libreboot` instead of `grub_bios`, because nani, one of
  the first machines to move, boots from the GRUB payload of Libreboot, and the gate `boot`
  imitates that payload in QEMU. The accounts of M3 joined M4 with the account database, since a
  login prompt needs no account. The names of the crates of the family `plan` and of the packages
  of concepts are proposed in `docs/plans/BOOT.md`. Recommendation: keep both changes and the
  names, and let `grub_bios` follow with the first machine that boots from a BIOS.

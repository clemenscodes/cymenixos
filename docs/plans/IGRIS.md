# The tree of Igris beside the tree of CymenixOS

This note is a plan under `docs/plans`, so it decides nothing. It extracts from the history of
Igris the design of the tree of ports that the owner approved, retains apart what he decided, what
stayed a proposal and what a later document replaced, and compares that design with the ports of
`src/adapter/system` and `src/adapter/flavors` as they were on 2026-11-30.

## The sources and their status

Every citation of `ports.md` and `machine.md` reads `docs/plans/ports.md` and
`docs/plans/machine.md` of Igris at the commit `f4a8a3d5`, as `ports.md:516` for its line 516.
Every citation of a page of `docs/design` reads that page at `e6e006d7^`, which is `f9136230` of
2026-11-21, the last state before the commit `e6e006d7` of 2026-11-22 removed it. A path that
starts with `plugins/` is a file below `packages/dsl/packages/plugins` at `e6e006d7^`, and the
configuration `qemu` is `packages/dsl/packages/configurations/qemu/default.dsl` at the same commit.

| Source | Date | Status |
|---|---|---|
| `ports.md` | its last version of 2026-10-14; `f108cbd9` removed it the same day | a plan: every name, type, default and operation in it is a proposal of the assistant of 2026-10-13 unless a sentence names the decision that decided it (`ports.md:3-11`); its decisions 1 to 39 are the owner's (`ports.md:1948-2108`) |
| `machine.md` | the same commit | the plan of the first machine, with the decisions of 2026-10-12 and of 2026-10-13 (`machine.md:645-846`) |
| `foundation.md`, `hardware.md`, `storage.md` | rewritten for the closed language between 2026-10-15 and 2026-10-27 | "The design is approved by the owner, and how it is stated in the closed language of `docs/design/language.md` awaits the approval of the owner" (`foundation.md:8-9`, `hardware.md:7-8`, `storage.md:7-8`) |
| `system.md` | the same period | "This page restates the design for the closed language, and the restatement awaits the approval of the owner" (`system.md:8-11`) |
| `options.md`, `plugin.md`, `checks.md` | the same period | no approval is recorded; each status states what the crate `dsl` implements |
| `language.md`, `build.md`, `builder.md`, `recipe.md`, `confirmation.md`, `comparison.md`, `web.md` | the same period | the language, the builder and the economy; searched for every statement about the tree, and their only such statements are examples, cited where they matter |
| the plugins and the configuration `qemu` | 2026-11-21 | the owner approved their form for the chain of the start, which binds the tree of ports of CymenixOS (`docs/ROADMAP.md`, owner, 2026-11-29) |

The later pages name no decision of `ports.md`. Where a later approved page states the opposite of
a decision of `ports.md`, this note marks the item of `ports.md` as replaced and names the later
passage. Whether the owner meant each of these changes is an open point of section 5.

Three words are used in one sense throughout. **Decided** is a statement of the owner or an
approval he gave, with its date. **Proposed** is a proposal of the assistant that no decision
covers. **Replaced** is an item that a later document states otherwise.

## 1. The tree of ports as decided

### 1.1 The tree at a glance

A line marked `port` is required, `Option` may be left out, `object` is a node with settings and
no adapter, and a line without a mark is a scope. The names in parentheses are the decided
adapters. The last column states the status of the key.

```
system                          object  identity                          decided, absent later
  hardware                      object  disks by role and serial number   decided
  users                         port    (Igris, later account_database)   decided
    root                        object  required, privilege System        decided, overridden 4.5
    (user)                      object  optional, privilege Owner         decided
  groups.(group)                object  gid                               decided
  storage                       port    (Igris, later root_storage)       decided
    pools.(pool)                port    (gpt, mbr, preserve)              decided
      firmware                  Option  (bios, uefi, hybrid)              decided
      partitions.(partition)    port    a setting in ports.md             later design
        filesystem              Option  (ext4, vfat, btrfs)               decided
        subpool                 Option  (zfs)                             later design
    disks                       port    (image)                           later design
    unlocking                   Option  out of scope, no plugin           later design
  startup
    bootloader                  port    (grub, limine)                    decided
flavors                         object  default flavor, no adapter        decided
flavors.(flavor)
  startup
    kernel                      port    (linux)                           decided
    initramfs                   port    (cpio)                            decided
    handoff                     port    (igris, later handoff_program)    decided
    init                        port    (runit)                           decided
  base
    userland                    port    (busybox)                         decided
    logging                     port    (svlogd)                          decided
    time                        Option                                    proposed
    power                                                                 proposed
  hardware
    detection                   port    (native, later linux_detection)   decided
    devices                     port    (mdev)                            decided
    graphics                                                              proposed, open
  virtualization
    hardware                    Option  (qemu)                            decided
  network                       Option                                    proposed, later plugin
  session
    login                       port    (busybox)                         decided
    console                     Option                                    proposed
    seat                                                                  proposed
    greeter                                                               proposed
    desktop                     Option                                    proposed
      panel, launcher, notifications, lock                                proposed
    audio                                                                 proposed
    shell                                                                 proposed
  services                                                                proposed level
    remote, printing                                                      proposed
    (service)                   port                                      decided key
  applications                                                            proposed level
    browser, mail, terminal, files, editor, images.viewer, images.editor,
    documents.viewer, documents.office, media.player, chat, passwords     proposed
  appearance                    object                                    decided concern, proposed key
    fonts.text, fonts.monospace, fonts.symbols   port                     decided form
  region, input, accessibility  object                                    decided concern, proposed key
preferences.(user)                      one entry for every declared user decided
```

The sources of the tree are `ports.md:116-163` (the tree of roles), `foundation.md:145-184` (the
tree of the later design) and the plugins.

### 1.2 The root `system`

What cannot exist once per flavor stays below `system`: the disks, the users, the storage and the
bootloader (`hardware.md` decision 12, `ports.md:101-104`). `system` contains everything whose change
needs a migration or a new installation, a flavor only what can be switched between two boots
without risk (`options.md:75-88`).

#### `system`

- **Decided.** `system` is an object, required, privilege `System`, with the one setting
  `identity` of the type `Identity`, directly at `system` and not at a node `system.machine`,
  because a machine has exactly one identity. The identifiers of the disks and partitions derive
  from the identity and the keys of their nodes. No default, since a default would give every
  machine that leaves it out the same identity (`ports.md:614-653`, decisions 5 and 13). The
  plugin `system` declares the object and names the plugins below it no longer (decision 28).
- **Proposed.** The name `System` of the type of the object, and the form of `Identity`
  (`ports.md:640-646`).
- **Replaced.** The later plugin `plugins/system/default.dsl` is a merge of the plugins below
  `system` and declares no option, so `identity` is absent from the later design.

#### `system.hardware`

- **Decided.** An object without an adapter whose setting `disks` is a `Map<Role, Disk>`, and
  the record `Disk` states only `serial_number SerialNumber`; the size is not declared, because
  detection reads it (owner, 2026-10-06; `hardware.md` decisions 4, 5 and 12; `ports.md:660-664`).
  No ordinal, no earliest device and no selection by kind, bus or size (`hardware.md` decision 4).
  Two disks of one serial number are an error of the program `duplicates`, a step of the adapter
  of detection (`ports.md:662-664`).
- **Later design.** `plugins/system/hardware/disks/default.dsl` declares `system.hardware` as a
  port without an adapter, `disks: Setting<Map<Identifier Disk>>`, privilege `System`, default
  empty, with `SerialNumber` a restricted `Text` of one line. `hardware.md:87-163` adds the field
  `namespace`, an `Option<Count>` for the namespaces of one NVMe controller, and
  `hardware.md` decision 9 adds the setting `inventory`, an `Option<Inventory>` that the command
  line writes and every port that needs a value of the hardware reads.
- **Proposed.** The setting `interfaces`, a `Map<Role, Interface>` whose record states the
  hardware address of the interface with a leaf type `Mac` (`ports.md:666-673`). The identifier of
  a display is open.

#### `system.users`, `system.users.root`, `system.users.(user)`, `system.groups.(group)`

- **Decided.** `system.users` is a port, required, privilege `System` (`ports.md:521-529`).
  `system.users.root` is a required object of privilege `System`, and `system.users.(user)` an
  optional object of privilege `Owner`, with the settings of the plugin of that day: `uid Uid`
  from 1 to 4294967294 (not for root), `password Option<Hash>`, `group Name` (`root` for root,
  `"{user}"` for a user), `groups List<Name> = []`, `description Option<Comment>`, and
  `home Login` (`/root` for root, `/home/{user}` for a user) (`ports.md:521-529`; the plugin
  `crates/plugins/system/users/plugin/src/lib.rs` at `f4a8a3d5`). Every group is declared as
  `system.groups.(group) { gid Gid }`, and a group a user names that no node declares is a compile
  error (decisions 15 and 33). The port guarantees the account database as `files`,
  `etc/passwd`, `etc/group` and `etc/shadow`, in the format the C library reads (decisions 16 and
  33). An activation adds the accounts and never replaces those files (`foundation.md:364-392`).
  A user is an account and no person, so a service account is a user like any other (owner,
  2026-10-13, `ports.md:242-244`: "ein user muss keine person sein. was ist mit dienstaccounts?
  machs einfach wirklich user.").
- **Proposed.** The setting `shell` leaves both objects, because it is the path of a program; the
  interactive shell becomes the role `flavors.(flavor).session.shell`, which a user changes in its
  preferences (`ports.md:585-590`). `api` none until the first service with an account of its own
  (`ports.md:602-603`). Adapters around BusyBox and shadow (`ports.md:606-612`).
- **Later design.** `plugins/system/users/default.dsl` declares `system.users: Port<Users>` with
  the files `/etc/passwd`, `/etc/group` and `/etc/shadow` and the operation `root_content`, and
  neither `root` nor `(user)`. Its adapter `account_database` writes root as the one account with a
  locked password (`plugins/system/users/account_database/README.md`). `foundation.md:165` draws
  `users.(user)` as a required port. `checks.md:49-50` checks two users of one uid, a user other
  than root with the uid 0, and a `:` or a line feed in a field, in the program of the adapter of
  `system.users`. `language.md:483-484` uses `system.users.root: Port<Root>` below
  `system.users: Port<Users>` as its example of a port below a port.
- **Overridden for CymenixOS.** The owner decided on 2026-11-30 that root is knowledge of an
  adapter and has no location in the domain (`docs/ROADMAP.md`), so `system.users.root` and every
  other mention of root in a port, a setting or the core is a difference this decision overrides.
  Section 4.5 lists each location.

#### `system.storage`

- **Decided.** A port with the adapter `Igris` and the program `duplicates`, which refuses a disk
  in two pools (`ports.md:679-682`). `system.storage` and `storage.disks` are one port (decision
  17). The storage yields the type of the file system of the root beside `root.identifier`
  (decision 25). The files `root.identifier` and `root.filesystem` (decisions 13 and 33). The
  image composes the disks, so the storage composes nothing (decision 31).
- **Proposed.** `dependencies [storage.pools, storage.pools.partitions.filesystem]`, so the
  storage finds the file system mounted at `/` itself; no setting and no `api`
  (`ports.md:706-739`).
- **Replaced.** `storage.md` decision 24 makes the root the setting `root` of `system.storage`, a
  `RootPartition` with `pool`, `partition` and `filesystem`, a `FileSystemKind` of `Ext4` and
  `Vfat`, as `root { pool system partition root filesystem Ext4 }`. The port depends on its pools
  and on no file system, since the file system of the root contains the initramfs, which contains
  the handoff, which depends on the storage. `plugins/system/storage/default.dsl` declares it with
  the files and the operation `root_description`, and its adapter is `root_storage`.
  `storage.md` decision 23 brings back the port `system.storage.disks`, which decision 17 had
  merged away.

#### `system.storage.pools.(pool)`

- **Decided.** Everything is a pool, a pool owns entire disks, and a disk belongs to exactly one
  pool; the settings `disks` and `partitions`; the size of a partition as an amount or a
  percentage; the order of the partitions; the adapters `Gpt`, `Mbr` and `Preserve`; a partition
  with `preserve`, `wipe` and `encrypt` (`ports.md:751-756`, decisions 1 to 12 of `storage.md` of
  that day). The identifiers of a disk and of its partitions derive from the machine, the pool and
  the partition (owner, 2026-09-30), the machine as its identity (`ports.md:756-761`). The bytes of
  the table of every disk are a file per entry (`ports.md:760-761`). The adapter of the pool alone
  computes the layout and yields it as `disks/(disk).layout` (decision 34). A partition of a boot
  method is marked by the field `role` of the record `Partition`, `role Efi` or `role Bios`
  (decisions 35 and 36). A pool `Preserve` declares only what is on its disks, each partition with
  `preserve` (decision 37). At most one partition of each `role` in a pool (decision 38). A
  placeholder in a name of `files` binds the entries of the list `disks` (decision 19).
- **Proposed.** The contract of `ports.md:785-813`: privilege `System`, required, dependencies
  `system`, `storage.pools.firmware`, `hardware.disks` and `virtualization.hardware`, files
  `disks/(disk).img`, `disks/(disk).layout` and `partitions/(partition).identifier`, settings
  `disks List<Role> = []` and `partitions Map<Name, Partition> = {}`, and the record `Partition`
  with `size Size = 100%` and `role Option<Purpose>`. The name `Purpose` of the type is a proposal
  (`ports.md:816-820`). The form of a layout, a line for every partition with its key, position and
  size (`ports.md:838-843`).
- **Replaced.** In the later design the partitions are a port of their own, the next entry, and a
  setting `partitions` beside the port `partitions.(partition)` is `DuplicateName`
  (`plugin.md:126-137`). `storage.md` decision 2 makes `disks` a `Set<Identifier>`, and the plugin
  `plugins/system/storage/pools/default.dsl` adds the operation `partition_tables` with the files
  `/disks/(disk)` and the dependencies `firmware`, `partitions`, `hardware` and
  `virtualization_hardware`. `storage.md` decision 13 replaces `Preserve` with the field
  `ownership` of a pool and a partition, `this_system` or `foreign_system`, and decisions 14, 15
  and 17 replace `wipe` and `encrypt` with `lifetime`, `persistence` and `encryption`.
  `storage.md` decision 3 retains `gpt` and `mbr`.

#### `system.storage.pools.(pool).firmware`

- **Decided.** An optional port with the adapters `Bios`, `Uefi` and `Hybrid`, where `Hybrid`
  uses the other two (`ports.md:865-872`). The firmware yields its boot methods as the value
  `methods`, a `List<Method>` of `Bios` and `Uefi` (decisions 13 and 22). No adapter of the
  firmware contributes a partition: the configuration declares the EFI system partition and the
  BIOS boot partition as ordinary partitions with `role` (decisions 20, 32, 35 and 36), and a pool
  whose firmware boots by UEFI or BIOS without such a partition is a compile error.
- **Proposed.** No setting, because the boot method is the word of the adapter
  (`ports.md:874-898`).
- **Replaced.** `storage.md` decisions 6, 10, 11 and 12 return to a firmware that contributes: the
  adapter `uefi` contributes an EFI system partition of 300 MiB mounted at `/efi`, `bios` a BIOS
  boot partition of 1 MiB on a disk of a pool `gpt`, and `hybrid_firmware` both, through the
  operation `partitions` of the port, which the pool calls and writes first. The plugin
  `plugins/system/storage/pools/firmware/default.dsl` declares that operation with the file
  `/partitions`, and `checks.md:35-38` states that no field of a partition marks it as bootable.

#### `system.storage.pools.(pool).partitions.(partition)`

- **Later design.** A required port of privilege `System` with `size: Setting<Option<Size>>`,
  `None` for the remainder, and `position: Setting<Count>`, the lowest first
  (`plugins/system/storage/pools/partitions/default.dsl`; `storage.md` decision 3). A partition has
  a file system, a subpool or `ownership foreign_system` (`storage.md` decision 4). It has the
  fields `ownership`, `lifetime` (`boot` or `system`), `persistence`, an `Option<Path>` for one
  with `lifetime boot`, and `encryption` (`plaintext` or `ciphertext`) (`storage.md` decisions 13
  to 17). An amount counts in powers of 1024, and every partition begins at a multiple of 1 MiB
  (`storage.md` decision 3).
- **Replaced.** In `ports.md` the partitions are the setting `partitions` of the pool, ordered by
  the map (`ports.md:797-813`).

#### `system.storage.pools.(pool).partitions.(partition).filesystem`

- **Decided.** An optional port with the setting `mount`; its adapter creates the content of the
  partition; the first adapters are `Ext4` and `Vfat`, then btrfs; ZFS, LVM and btrfs with volumes
  are subpools and no file system (`ports.md:947-954`). The value `kind` of the type `Kind`, an
  enumeration of the types of file systems, and the operation `format` with its argument `content`
  (decision 33). The image calls `format` once, as a call per entry (decisions 30 and 31).
- **Proposed.** `format` with the arguments `content File` and `size Amount` and the file
  `partition.img`; the names `size` and `partition.img` (`ports.md:955-997`). Adapters `Btrfs`
  with `--rootdir` and `Xfs` (`ports.md:1009-1016`). A label, a size of a block or a feature of
  one file system is a setting of its adapter (`ports.md:1006-1007`).
- **Replaced.** The plugin `plugins/system/storage/pools/partitions/filesystem/default.dsl` names
  the setting `mount_point: Setting<Path>`, required, replaces `format` with the operation
  `partition_content` and its file `/partition`, has no value `kind`, and depends on the
  partition, the pool, the bootloader, the users and the init of every flavor. The file system
  that contains `/boot` calls `boot_files` of the bootloader (`storage.md:330-338`).

#### `system.storage.pools.(pool).partitions.(partition).subpool`

- **Later design.** An optional port beside the file system, a pool inside the partition with
  volumes of its own, such as ZFS, LVM or btrfs. Its adapter is the subpool, such as `zfs`, and
  its setting `volumes`, a `Map<Identifier Volume>`, states each volume with `mount_point`,
  `lifetime`, `persistence` and `encryption`. A partition states at most one of the two ports
  (`storage.md` decision 4). The subpool `zfs` comes after the first chain (`storage.md`
  decision 5; `foundation.md:234`).

#### `system.storage.disks`

- **Replaced in `ports.md`.** Decision 17 merged `storage.disks` into `system.storage`, and
  decision 31 moved the composing of the disks to the image, `virtualization.hardware`.
- **Later design.** A required port that composes every disk from the artifacts of the adapters
  and knows no format, with the adapter `image` (`storage.md` decision 23; `foundation.md:163`
  and `foundation.md:235`; `plugins/system/storage/disks/default.dsl`). It depends on the pools,
  their firmware, every file system, the bootloader and the virtual hardware of every flavor.

#### `system.storage.unlocking`

- **Later design.** An optional port with one policy per machine, out of scope; its plugin is
  created when encryption enters the roadmap (`storage.md` decision 18; `foundation.md:206-207`).
  `ports.md:681` named it `storage.unlock`.

#### `system.startup.bootloader`

- **Decided.** A required port with `dependencies [storage.pools]`; GRUB and limine are the first
  adapters, each for UEFI and the legacy BIOS, GRUB first; kernels and initramfs images are retained
  at `/boot`, named by their hash; systemd-boot is no adapter (`ports.md:1027-1034`). The files of
  each boot method are the result of an operation asked for that method (decision 22), named
  `bios` with the files `sector` and `partition`, and `uefi` with the file `program` (decision 33).
  Generations in the menu are deferred to phase 4 (decision 23).
- **Proposed.** Dependencies `storage.pools`, `storage.pools.firmware`, `startup.kernel`,
  `startup.initramfs` and `flavors`; the setting `timeout` of a type `Seconds` without a default,
  and whether zero means no menu is open; the directory a bootloader reads its modules from is a
  setting of its adapter (`ports.md:1039-1082`). Every adapter implements both operations, so an
  adapter whose program serves one method alone does not fit (`ports.md:1093-1094`). Adapters
  `Grub`, `Limine`, one around syslinux, and the kernel as a program of UEFI refused
  (`ports.md:1084-1091`).
- **Later design.** The plugin `plugins/system/startup/bootloader/default.dsl` has no setting and
  depends on the pools, their firmware, the kernel and the initramfs of every flavor and
  `flavors`. Its operations are `boot_files`, whose arguments are a `BootFileSystem` with `kind`
  and `mount_point`, and `boot_code`; `storage.md:314-329` adds `system_partition` and the calls
  of `kernel_image` and `archive`. The EFI system partition never contains a kernel
  (`storage.md` decision 6), limine needs `/boot` on `vfat`, and GRUB refuses `/boot` in a subpool
  `zfs` (`storage.md` decision 9). The adapter of the plugin is `grub`, for the legacy BIOS so far.
- **Replaced.** The operations `bios` and `uefi` of decisions 22 and 33 are absent from the later
  plugin.

### 1.3 The root `flavors`

#### `flavors`

- **Decided.** An object without an adapter whose field `default` names the default flavor
  (`ports.md:1680-1684`). A machine names its flavors as the entries of `flavors.(flavor)`, and a
  flavor belongs to the machine that names it (`hardware.md` decision 10).
- **Replaced.** `plugins/flavors/default.dsl` declares `flavors: Port<Flavors>`, privilege
  `System`, with the setting `default_flavor` of the type `Entry<flavors>`, which admits exactly
  the names of the flavors; no flavor is named `default_flavor` or `adapter`
  (`foundation.md:195-204`, `options.md:65-73`).

#### `flavors.(flavor).startup.kernel`

- **Decided.** A required port with the setting `parameters`, a `List<Parameter>`, and the first
  adapter `linux`; a kernel is named by its hash at `/boot` (`ports.md:1100-1102`). The source of
  the modules of the boot (owner, 2026-10-13): the port of the kernel depends on the ports that know
  what the machine has and reads their values, such as the bus of the virtual disks and the type
  of the file system of the root, and only the adapter `Linux` translates them into modules; a
  setting of the adapter, `adapters { linux { modules [..] } }`, adds what the owner wants and
  replaces nothing (`ports.md:1150-1161`). Another kernel is a change of this one adapter and of
  the adapters the compiler names as unfit; the value `interface` of the type `Interface` names the
  interface every program is built for (`ports.md:1163-1182`, decision 13). The file `modules`
  (decision 13).
- **Proposed.** The file `kernel` (`ports.md:1127-1128`). Which drivers the kernel contains is a
  setting of its adapter today and a value derived from the hardware later (`ports.md:1141-1143`).
- **Later design.** `plugins/flavors/startup/kernel/default.dsl` has the value structure with
  `interface: Interface` (only `Linux`), the file `/kernel` and the operations `kernel_image` and
  `modules`, and no setting `parameters`.

#### `flavors.(flavor).startup.initramfs`

- **Decided.** A required port; the archive contains only static programs, its `/init` is the
  handoff, and there is no script (owner, 2026-09-30, `ports.md:1194-1198`). The setting
  `modules` leaves the port, because it names internals of Linux (decision 6). The initramfs reads
  nothing of the init and the userland (decision 24), and reads `root.identifier` of the storage
  (decision 12). The first adapter is `cpio`, an archive in the format `newc`
  (`foundation.md:223`).
- **Proposed.** Dependencies `storage.pools`, `system.storage` and `startup.kernel`; the file
  `initramfs`; no setting; the handoff a need of the adapter and no dependency of the port
  (`ports.md:1206-1234`). A generator that assembles scripts does not fit (`ports.md:1236-1240`).
- **Replaced.** `system.md:153-171` names the modules of the initramfs again "in a setting of the
  port of the initramfs" and lets `cpio` select them with `modules.dep`; that page awaits approval.
  The plugin `plugins/flavors/startup/initramfs/default.dsl` has no such setting, depends on the
  pools, the storage, the kernel, the handoff, the init and the userland, yields `/initramfs` and
  has the operation `archive`.

#### `flavors.(flavor).startup.handoff`

- **Decided.** The first program of the system, a static program of Igris that the initramfs
  contains as `/init`. It has no shell, checks no file system, unlocks nothing, never exits, waits
  for the disk without a deadline, waits forever after an error with its reason printed, finds the
  root by the identifier of its partition and starts `/sbin/init` of the root (owner, 2026-09-30
  and 2026-10-05, `ports.md:1247-1256`). The type of the file system of the root reaches it
  through its call (decision 25), as the argument `filesystem` (decision 33).
- **Proposed.** No dependency and no setting; the operation `handoff` with the arguments `root`,
  `filesystem` and `modules`, each a `File`, and the file `init` (`ports.md:1258-1296`).
- **Later design.** `plugins/flavors/startup/handoff/default.dsl` depends on the storage, the
  kernel and the init of its flavor and has the operation `handoff_program` with `/init`,
  `/handoff/root.identifier`, `/handoff/root.filesystem` and `/handoff/program.path`; its adapter
  is `handoff_program` (`foundation.md` names it `handoff`, `foundation.md:222`).

#### `flavors.(flavor).startup.init`

- **Decided.** Process one never exits; the first adapter is `runit`; an adapter that needs the
  init calls the operations of its API and never a program of one adapter (`ports.md:1306-1310`;
  `machine.md` decision 4 of 2026-10-12: "nur die funktionen die der port bereitstellt kann der
  andere adapter nutzen. er hat keine ahnung welches init system dahinter steckt."). The init
  needs no logging (decision 3; owner: "es braucht kein base.logging. das logging is ja eh was auf
  ein systemverzeichnis persistiert wird und nicht was auf einer seriellen konsole erscheint.").
  The caller of `supervise` connects its service to the logging, and a caller that passes no
  `log` decides that the service retains none (decision 8). `supervise` takes `arguments List<Text>`
  (decision 26), and the name `log` (decision 13). An adapter of OpenRC yields the scripts OpenRC
  requires (decision 14).
- **Proposed.** The file `sbin/init`; the operations `supervise` with `service Name`,
  `program Executable`, `arguments` and `log Option<Executable>`, `prepare` with `task` and
  `program`, and `halt` with the file `halt`; no setting (`ports.md:1312-1387`). Adapters around
  s6, OpenRC and dinit (`ports.md:1389-1396`).
- **Later design.** `plugins/flavors/startup/init/default.dsl` depends on the userland, the
  logging, the login, the devices and the detection of its flavor and yields `/sbin/init`, with
  the operations `program_path` and `root_content`, so the init reads the services of those ports
  instead of being called by them. `storage.md:380-397` gives the init the operation
  `state_persistence`, which bind mounts the paths of state.

#### `flavors.(flavor).base.userland`

- **Decided.** A required port with the first adapter `busybox`; the handoff requires the empty
  directories `/dev`, `/proc`, `/sys` and `/run` on the root (`ports.md:1411-1413`).
- **Proposed.** The file `bin/sh`; which directories every root contains is open
  (`ports.md:1415-1434`).
- **Later design.** The plugin yields `/bin/sh` and has the operation `root_content`; its adapter
  is `userland_busybox` (`plugins/flavors/base/userland/default.dsl`).

#### `flavors.(flavor).base.logging`

- **Decided.** A required port with the first adapter `svlogd`; `/var/log` belongs to it and
  persists when its description declares `persist` (`ports.md:1447-1449`). The logging persists
  in a directory of the system and is not what appears on a console (owner, 2026-10-13). An
  adapter whose steps are all calls is valid (decision 11).
- **Proposed.** The setting `retention` of the type `Amount` without a default, and the operation
  `record` with the argument `service` and the file `log` (`ports.md:1451-1493`).
- **Later design.** The plugin has the operation `root_content` alone, and its adapter `svlogd`
  the setting `recipe` (`plugins/flavors/base/logging/default.dsl`). Persistence becomes
  `state_lifetime system` at the port (`storage.md` decision 16 and `storage.md:380-397`).

#### `flavors.(flavor).base.time` and `flavors.(flavor).base.power`

- **Proposed.** `base.time` is optional, with `servers List<Host>` and no default, because a
  running system contacts no server of Igris and no other server follows from the domain; adapters
  chrony, OpenNTPD and the ntpd of BusyBox (`ports.md:1732-1756`). The time zone is a value of
  `region`. `base.power` names the action for the button of power, the lid and idling from a list
  the port defines, with adapters around acpid (`ports.md:1808-1813`).

#### `flavors.(flavor).hardware.detection`

- **Decided.** Detection is a service of the installed system, at this key; its adapter declares
  the program and starts it through the API of the init, and its first adapter is `native`; where
  the program records the facts and how an inventory reaches the configuration are settings of the
  port (owner, 2026-10-13, `ports.md:1548-1558`; `hardware.md` decisions 1 and 3). The views are
  derived identically for every adapter (`hardware.md:235-238`).
- **Proposed.** The setting `inventory Path = "/var/lib/igris/inventory.json"` and the
  dependency `hardware.disks`; the second setting is open (`ports.md:1560-1586`).
- **Later design.** `plugins/flavors/hardware/detection/default.dsl` names the setting
  `facts_path` with the default `/var/lib/detection/facts.dsl`, the values of the structure
  `Supervision` with `service_name`, `command_line` and `persistence` (`Continuous` or `Once`), the
  dependency `hardware` and the operation `root_content`; the adapter is `linux_detection`
  (`hardware.md:240-285`).

#### `flavors.(flavor).hardware.devices` and `flavors.(flavor).hardware.graphics`

- **Decided.** `hardware.devices` is a required port with the first adapter `mdev`
  (`ports.md:1597-1598`). The library of the devices is decided when the desktop arrives
  (decision 27). The drivers and the firmware for the detected devices follow from the inventory
  (`hardware.md` decision 9).
- **Proposed.** No setting; who may use a kind of device is a group of `system.groups`; adapters
  around mdevd and eudev (`ports.md:1600-1619`). `hardware.graphics` follows from the view
  `graphics` of the inventory, and whether it is a port or a derived value is open
  (`ports.md:1815-1820`).
- **Later design.** The plugin has the operation `root_content`
  (`plugins/flavors/hardware/devices/default.dsl`).

#### `flavors.(flavor).virtualization.hardware`

- **Decided.** An optional port with the setting `disks`, a `Map<Role, Disk>` whose record states
  `size Amount`, and the first adapter `qemu`; the firmware of QEMU follows from the firmware of
  the pool, SeaBIOS for `bios` and OVMF for `uefi`; further options such as the memory are added
  when a flavor needs them (`hardware.md` decision 11; `ports.md:1631-1637`). The word is
  `virtualization` and not `virtual` (`hardware.md` decision 11). The image composes the disks and
  binds their names at `files ["disks/(disk).img"]` of this port (decision 31).
- **Proposed.** The dependencies `storage.pools`, `storage.pools.firmware`,
  `storage.pools.partitions.filesystem` and `system.startup.bootloader`, and the four steps of the
  composing (`ports.md:1648-1673`).
- **Replaced.** The plugin `plugins/flavors/virtualization/hardware/default.dsl` has the settings
  `disks: Setting<Map<Identifier Disk>>` and `memory_size: Setting<Amount>`, required, and no
  file; the composing moved to `system.storage.disks` (`storage.md` decision 23), and the adapter
  `qemu` yields the program `/start` (`system.md:242`).

#### `flavors.(flavor).network`

- **Proposed.** An optional port with `hostname Name` and `connections Map<Role, Connection>`,
  keyed by the role of an interface of `system.hardware`, the name resolution and the proxy of the
  network as its values; wireless waits for secrets (`ports.md:1696-1730`, `ports.md:481-482`).
- **Later plugin.** `plugins/flavors/default.dsl` declares `flavors.(flavor).network` as an
  `Option<Port<Network>>` without a setting, which depends on `system.hardware`.

#### `flavors.(flavor).session`

- **Decided.** `session.login` is a required port, the login at the console, with the first
  adapter `busybox`, getty and login of one BusyBox; the gate requires `login:` in QEMU
  (`ports.md:1507-1509`). The login reads the accounts from the files of the port of the users
  (decision 16). The greeter belongs to the system and not to a user (owner, 2026-10-13:
  "der loginmanager ist außerhalb von users, also gehört er zum system.").
- **Proposed.** `session.login` with `consoles List<Terminal>` and no default
  (`ports.md:1511-1537`), and agetty with the login of shadow as a second adapter
  (`ports.md:1539-1541`). `session.console`, optional, depends on `input` and `appearance`
  (`ports.md:1780-1799`). `session.seat` with seatd; whether elogind counts as systemd is a
  question of the owner (`ports.md:1822-1826`). `session.greeter` with greetd
  (`ports.md:1828-1831`). `session.desktop`, privilege `Owner`, optional, depends on
  `appearance`, `input`, `accessibility` and `region`, with `displays Map<Role, Display>`,
  `bindings Map<Chord, Action>` and `idle Option<Seconds>`; `panel`, `launcher`, `notifications`
  and `lock` below it; an integrated desktop fills them itself (`ports.md:1833-1874`).
  `session.audio` with PipeWire (`ports.md:1876-1881`). `session.shell`, the interactive shell
  with the file `bin/shell` (`ports.md:1801-1806`).
- **Later plugin.** `plugins/flavors/session/login/default.dsl` has the operation
  `root_content` and no setting; its adapter is `login_busybox`.

#### `flavors.(flavor).services`

- **Decided.** A service the owner adds that needs nothing but supervision is an entry of
  `services.(service)`, a well-known role is a fixed key with a typed contract, and a role new to
  Igris is a port of a plugin of the owner (decision 4). `foundation.md:183` draws
  `services.(service)` as a port declared by the plugin that ships a service.
- **Proposed.** The level `services` and the roles `services.remote`, with OpenSSH and Dropbear,
  and `services.printing` (`ports.md:1758-1771`, `ports.md:144-147`).

#### `flavors.(flavor).applications`

- **Proposed.** The level `applications` and its roles `browser`, `mail`, `terminal`, `files`,
  `editor` (the editor of text), `images.viewer`, `images.editor`, `documents.viewer`,
  `documents.office`, `media.player`, `chat` and `passwords`. Every role depends on `appearance`,
  `region`, `input` and `accessibility`, states the kinds of content it opens, and states nothing
  about the look of its program; its settings are what a person decides about the activity
  (`ports.md:148-160`, `ports.md:1883-1906`).

### 1.4 `preferences.(user)`

- **Decided.** To add or remove a user changes the system, and to change what a user prefers
  changes nothing of the system (owner, 2026-10-13: "aber wenn ein user existiert und für diesen
  nutzer wechselt man von firefox auf chromium? das ist harmlos."). `preferences` is a level of its
  own beside `system` and `flavors`, with the entries `preferences.(user)`; the word is the
  owner's. The key of an entry names a user that `system.users` declares, checked by the macros
  ("preferences muss automatisch checken welche users deklariert wurden und nur diese zulassen.").
  An entry and every field of it are optional, and a field left out is the value of the flavor
  ("optional, also die auszulassen wäre okay, dann gilt der default für jeden user"). An entry
  states only ports of the level of a user; a port of the system in it is a compile error. A change
  of an entry is no migration, and its nodes have the privilege `Owner`. An entry may live in a
  file of its own (`ports.md:235-297`). The binding of an entry follows the rule of an exception
  (decision 9). The later design retains the placeholder as `preferences.(user in $users::User)`
  (`foundation.md:325-332`, `options.md:43-46`).
- **Decided, the split.** The system contains, for every user, the kernel, the drivers, the
  firmware, the drivers of the graphics, the bootloader, the initramfs, the init, the storage and
  file systems, the accounts and groups, the seat and the greeter, the network, the firewall and
  the name of the machine, the clock and its synchronisation, the logging, the power and the
  services. The preferences of one user contain the desktop and its compositor, the sound server, the
  applications of every role, the theme, fonts, colors and pointer, the language, formats and the
  time zone a user reads, the layout of the keyboard and the behaviour of the pointer, the shell
  and the accessibility (owner, 2026-10-13, `ports.md:299-334`). The desktop states what it needs
  of the system under `needs`, and a need the flavor does not serve is a compile error ("ja klar,
  die rechte die der compositor braucht gibt der halt an."). The network is the system for now.
  This "system" means what serves every user, so it covers ports of a flavor as well as the root
  `system`.

### 1.5 The concerns and their exceptions

- **Decided.** A concern that spans every tool is defined once and reaches every tool, and an
  outlier is declared explicitly per tool (owner, 2026-10-13, `ports.md:343-351`: "wer eine font
  ändert, ändert sie nicht an 100 stellen für 100 tools sondern will sie überall ändern. ausreißer
  müssen explizit pro tool deklariert werden."). A font serves a use, the text, the code and the
  symbols, and each use is a port of its own with a fixed key below `appearance.fonts`, whose
  adapter is the family, as `appearance.fonts.monospace` with `adapter Iosevka`; there is no map of
  fonts (owner, 2026-10-13, `ports.md:369-377`). The size of a font is the leaf type `Points`
  (decision 13). The family is the value `family Text` every adapter of a font states
  (`ports.md:442-449`, decision 1). An exception is stated at the role, as
  `terminal { adapter Kitty appearance { fonts { monospace { size 14 } } } }`, in a type in which
  every field is optional, and the stated field wins in the binding (decision 9;
  `ports.md:451-472`; `machine.md:552-560`). An exception per adapter under `adapters` is refused,
  because it concerns the role (`ports.md:470-472`).
- **Proposed.** The keys `flavors.(flavor).appearance`, `region`, `input` and `accessibility`,
  each an object of the flavor with privilege `Owner`, and their settings: appearance with the
  palette, the fonts, the scale and the size of the pointer; region with the language, the formats
  and the time zone; input with the layout of the keyboard and its variant, the speed of the
  pointer, the direction of scrolling and tapping; accessibility with a scale of text, high
  contrast and reduced motion (`ports.md:353-361`). `Palette` as a record of colors and the leaf
  types `Color` and `Scale` (`ports.md:377-379`, `ports.md:425-429`). The font of symbols as
  `appearance.fonts.symbols` (`ports.md:429`). The default application of a kind of content
  follows from the role, and which type states a kind of content is open (`ports.md:474-484`).

### 1.6 The privileges

The privileges belong to the approved design: `foundation.md` decision 10 states that they follow
the section Privileges of `plugin.md`, and `foundation.md:318-332` states them again.

- **The enumeration.** `Privilege` is the builtin enumeration `{ System Owner }`. `System`, the
  administrator of the machine, may change every node, and `Owner`, the person a node belongs to,
  may change it without the system (`plugin.md:264-268`; `foundation.md:318-323`).
- **Where a privilege is stated.** A port has the field `privilege`, an `Option<Privilege>` whose
  default is the privilege of the nearest node above (`plugin.md:152-154`). A setting
  `Setting<T>` has the field `privilege`, an `Option<Privilege>` whose default is the privilege of
  its node (`plugin.md:231-234`). A scope has the one field `description` and no privilege
  (`plugin.md:108`).
- **Inheritance.** A stated privilege is the privilege of what states it and of every node below
  it. A node that states none has the privilege of the nearest node above it that has one, and
  `System` where no node above it states one. A setting that states none has the privilege of its
  node. A privilege acts downward alone, so a setting with `System` in a port with `Owner` makes
  that setting `System` and leaves its port as it is (`plugin.md:270-275`). No node takes on the
  strictest privilege of its children (`foundation.md` decision 10, `foundation.md:76-77`).
- **The ownership of a node.** A node belongs to the user `alice` where its key names the entry
  `alice` at `system.users`, as `system.users.alice`, or names it at a placeholder declared as
  `(user in $users::User)`, as `preferences.alice` below `preferences.(user in $users::User)`
  (`foundation.md:327-330`). That placeholder admits only the names of the entries of the port
  `User` of the plugin `users` (`language.md:646-647`, `options.md:43-46`), which is how the owner's
  demand that `preferences` admits only declared users is met (`ports.md:276-279`).
- **The enforcement.** The command line is designed to enforce privileges whenever it changes a
  value of a configuration. Root acts with `System`. Every other user acts with `Owner` on the
  nodes that belong to that user and on no other node. The command line knows the port
  `users::User` of the plugins of Igris for this, because it is the program that maps the account
  it runs as to an entry of the configuration, and the language and the evaluator know nothing of
  it (`foundation.md:325-332`). The manifest of every system records the privilege of every node
  in the field `privilege` of `ManifestNode` (`foundation.md:336-351`). The sentence "Root acts
  with `System`" names root in the domain and is overridden for CymenixOS, as section 4.5 states.
- **The privileges in `ports.md`.** The nodes of an entry of `preferences.(user)` have the
  privilege `Owner`, "which the model already knows beside `System`", and a change of them is no
  migration (rule 5, `ports.md:287-288`, decided with the preferences on 2026-10-13).
  `system.users` and `system.users.root` have `System`, and `system.users.(user)` has `Owner`
  (`ports.md:521-523`, decided). The proposed contracts state `Owner` for `system.groups.(group)`
  (`ports.md:552-553`), the concern `appearance` and the ports of the fonts (`ports.md:384-409`),
  `session.desktop` (`ports.md:1842-1843`) and `applications.browser` (`ports.md:1895-1896`), and
  `System` for every other port.
- **The privileges in the plugins.** Every port of the plugins at `e6e006d7^` states
  `privilege System` or inherits it, and the settings `disks` of `system.hardware` and
  `default_flavor` of `flavors` state `System`, so no node of the chain of the start belongs to a
  user. `options.md:405-413` illustrates the downward rule with a port of a user of privilege
  `Owner` whose setting `groups` is `System`, so the owner of a user changes its shell and not its
  groups; that example is no plugin of Igris.

## 2. The rules that bind the shape of the tree and of a configuration

| Rule | Status and citation |
|---|---|
| A port is stated in the language of the operating system as a domain; no name of a program, no file format, no flag and no convention of paths of one implementation appears in it | owner's goal of 2026-10-13 ("jegliche hardware software interaktion soll abstrahiert fachlich verstanden sein"), rule 1 of `ports.md:31-34` |
| What only one implementation needs is a setting of its adapter, under `adapters { (name) { .. } }` of the node; a setting of a port binds every adapter | rules 2 and 3 of `ports.md:35-41`; `machine.md:165-221` |
| A node selects exactly one adapter, and the blocks of the other adapters under `adapters` do nothing | `machine.md:217-218`; `options.md:152-172` |
| What a build computes is a file, never a value; a value is a literal every adapter states | rule 5 of `ports.md:46-48`; decision 1 |
| `api` contains only operations another port needs by its domain; a check is no operation but a step of an adapter | rules 6 and 9 of `ports.md:49-60`; decision 10; `checks.md` |
| A dependency of a port binds every adapter; what one adapter uses was its `needs` | rule 7 of `ports.md:52-54`; replaced by `foundation.md` decision 6, under which adapters depend on each other only through the dependencies of their ports |
| A device is a role the owner names and an identifier it reports, never an ordinal or a shared property | rule 8 of `ports.md:55-57`; `hardware.md` decision 4 |
| A role of the system is a port named for what it does for the owner, and its adapter is the program | owner, 2026-10-13 ("ich will in der configuration niemals irgendwelche individuellen software programme lesen außerhalb von den adapternamen."), rules 1 to 5 of `ports.md:86-104` |
| The word of the adapter is the only word of a configuration that names a program; a key named for a tool is a role not yet found | rule 2 of `ports.md:90-92`, rule 10 of `ports.md:61-62` |
| A program that fills no nameable role is a sign of a missing role, so no port of packages exists | rule 4 of `ports.md:96-98` |
| A well-known role is a fixed key, a supervised service an entry of `services.(service)`, a new role a port of a plugin of the owner | decision 4 |
| A role belongs to a flavor, and to `system` only where it cannot exist once per flavor | rule 5 of `ports.md:101-104`; `hardware.md` decision 12 |
| Every role of a flavor is optional unless a running system cannot start without it | `ports.md:183-186` |
| No vendor as a key, no program as a key or a value, no switch per feature, no conflation of roles, no value assembled into the format of a tool | `ports.md:210-233`, the reading of the old tree of CymenixOS |
| A concern lives once and reaches every adapter as a dependency; an exception is stated at the role | rule 11 of `ports.md:63-65`; decision 9 |
| A caller sets up the adapters and ports it uses completely | owner, 2026-10-13 ("aufrufer verbindet beides, bzw richtet die adapter und ports immer komplett ein"), rule 12 of `ports.md:66-69`; decision 8 |
| The system and the preferences are two kinds of change, and `preferences.(user)` is a level of its own | owner, 2026-10-13, `ports.md:235-334` |
| A port may have ports below it; a key below a port whose name is a setting, `adapter`, `adapters` or `port` of that port is `DuplicateName` | `plugin.md:96-137`; `options.md:28-33` |
| A placeholder `(n)` admits any name and `(n in m)` only what `m` yields; the port of a key is the one with the fewest placeholders, and a tie is `AmbiguousPort` | `options.md:35-46` |
| An entry of a placeholder is never named as a key of its block, so no flavor is named `adapter`; a setting beside the entries takes a name no entry needs, as `default_flavor` | `options.md:65-73` |
| A port that is no `Option` and ends in a placeholder has at least one entry | `options.md:60-63` |
| An adapter and a dependency name a port by its plugin and its name, never by its key, so a change of the tree changes no adapter | `foundation.md:191-193`; `plugin.md:141-151` |
| `Privilege` is `{ System Owner }`: `System`, the administrator of the machine, changes every node, and `Owner`, the person a node belongs to, changes it without the system | `plugin.md:264-268`; `foundation.md:318-323` |
| A port and a setting may state a privilege, which binds what states it and every node below it; a node without one has the privilege of the nearest node above, `System` at the top; a setting without one has the privilege of its node; a privilege acts downward alone | `plugin.md:152-154`, `plugin.md:231-234`, `plugin.md:270-275` |
| No node takes on the strictest privilege of its children | `foundation.md` decision 10 |
| A node belongs to a user where its key names the entry of that user at `system.users` or at a placeholder `(user in $users::User)`, as `preferences.(user in $users::User)` | `foundation.md:327-330`; `language.md:646-647` |
| The command line enforces the privileges at every change of a value: the administrator acts with `System`, every other user with `Owner` on its own nodes alone, and the language and the evaluator know nothing of it | `foundation.md:325-332`; its words "Root acts with `System`" are overridden, section 4.5 |
| The nodes of `preferences.(user)` have the privilege `Owner`, and a change of them is no migration | owner, 2026-10-13, rule 5 of `ports.md:287-288` |
| The manifest records the privilege of every node | `foundation.md:336-351` |
| The name of every setting contains a noun, and a choice between states is an enumeration and no `Boolean` | `storage.md` decision 22 |
| A new leaf type enters with the contract that needs it, with a strict reader | decision 7 |
| A placeholder in a name of `files` names every entry of a map or a list of the settings | decisions 2 and 19 |
| A call to a port with entries is a call per entry | decision 30 |
| Every program is encapsulated by the adapter of the port whose task it performs, and a composing step starts no program that knows the formats of others | `foundation.md` decisions 19 and 20 |
| The tree is what the composed plugins declare; a key no plugin declares is an error | `foundation.md` decision 9 |
| Every component is exchangeable by one value, the adapter one port selects | `foundation.md:14-18` |
| The properties of every system: the Filesystem Hierarchy Standard with real files, no store, no systemd, accounts added and never replaced | `foundation.md:364-392`; they are no choice of a flavor |

## 3. The decisions

### 3.1 The decisions 1 to 39 of 2026-10-13 in `ports.md`

| Decision | Content | Citation | Later state |
|---|---|---|---|
| 1 | a port and an operation may declare `values`, literals every adapter states | `ports.md:1953` | retained, `plugin.md:140-225` |
| 2 | a name in `files` may name every entry of a map of the settings | `ports.md:1958` | retained, `plugin.md:198-203` |
| 3 | the init needs no logging | `ports.md:1960` | the later plugin makes the init depend on the logging to read its services |
| 4 | a well-known role is a fixed key, a supervised service an entry of `services.(service)`, a new role a port of a plugin of the owner | `ports.md:1961` | retained, `foundation.md:183` |
| 5 | the identity of the machine is a setting at `system`, and the identifiers of the partitions derive from it | `ports.md:1964` | absent from the later plugins |
| 6 | the setting `modules` leaves the initramfs | `ports.md:1968` | `system.md:153-171` names a setting of modules again |
| 7 | a new leaf type enters with its contract and a strict reader | `ports.md:1971` | |
| 8 | the caller of `supervise` connects its service to the logging, and no `log` means no log | `ports.md:1973` | |
| 9 | every concern has a type with every field optional; a field stated at a role or in `preferences.(user)` wins | `ports.md:1979` | |
| 10 | a check is no operation of an API | `ports.md:1983` | retained, `checks.md` |
| 11 | an adapter whose steps are all calls is valid | `ports.md:1986` | |
| 12 | a call to a needed port with several entries stays an error, and the initramfs reads `root.identifier` | `ports.md:1990` | replaced by decision 30 |
| 13 | the names `identity`, `Identity`, `methods`, `Method`, `partitions` of the firmware, the file `modules`, `root.identifier`, `interface`, `Interface`, `log` and `Points` | `ports.md:1993` | `partitions` of the firmware went by decision 36 |
| 14 | an adapter of OpenRC yields the scripts OpenRC requires | `ports.md:1998` | retained, `foundation.md` decision 11 |
| 15 | every group is declared as `system.groups.(group) { gid .. }` | `ports.md:2004` | |
| 16 | the port of the users guarantees the account database as `files` | `ports.md:2006` | retained, `plugins/system/users/default.dsl` |
| 17 | `system.storage` and `storage.disks` are one port | `ports.md:2009` | replaced by `storage.md` decision 23 |
| 18 | a program of the adapter of the storage decides the positions of the partitions | `ports.md:2011` | replaced by decision 34 |
| 19 | a placeholder of `files` binds the entries of a list | `ports.md:2014` | |
| 20 | the partition the firmware contributes becomes an ordinary node with `Vfat` | `ports.md:2016` | replaced by decision 32, then by `storage.md` decision 6 |
| 21 | the storage composes the disk | `ports.md:2018` | replaced by decision 31 |
| 22 | the files of each boot method are the result of an operation for that method, and the firmware yields its methods as `values` | `ports.md:2020` | the later plugin has `boot_files` and `boot_code` instead |
| 23 | generations in the menu are deferred to phase 4 | `ports.md:2022` | |
| 24 | the initramfs reads nothing of the init and the userland | `ports.md:2023` | the later plugin depends on both again |
| 25 | the storage yields the type of the file system of the root, and the call of the handoff passes it | `ports.md:2025` | retained as `/root.filesystem`, `storage.md` decision 24 |
| 26 | `supervise` takes `arguments List<Text>` | `ports.md:2027` | |
| 27 | the library of the devices is decided when the desktop arrives | `ports.md:2029` | |
| 28 | the plugin `system` declares the object `system` with `identity` and names the plugins below it no longer | `ports.md:2031` | the later plugin `system` is a merge without the object |
| 29 | the image takes every declaration of the machine as an input | `ports.md:2034` | |
| 30 | a call to a port with entries is a call per entry, read as `steps.(call).file("(entry)/(file)")` | `ports.md:2042` | retained in substance, `plugin.md:387-440` |
| 31 | the image composes the disks, and the calls of `format`, `bios` and `uefi` belong to the virtual hardware | `ports.md:2052` | replaced by `storage.md` decision 23 |
| 32 | the configuration declares the node of the EFI system partition, and a pool of UEFI without it is a compile error | `ports.md:2060` | replaced by `storage.md` decision 6 |
| 33 | the names `system.groups.(group) { gid Gid }`, `etc/passwd`, `etc/group`, `etc/shadow`, `root.filesystem`, `kind`, `Kind`, `bios`, `uefi` and their files, `format`, `content`, and `filesystem` of the handoff | `ports.md:2064` | `format`, `bios` and `uefi` absent from the later plugins |
| 34 | the pool yields a layout per disk, and only its adapter computes positions | `ports.md:2071` | `storage.md` decision 3 and `storage.md:304-313` retain the positions in the adapter of the pool |
| 35 | the EFI system partition is recognised by `role Efi`, never by its key or by `Vfat` | `ports.md:2076` | replaced by `storage.md` decision 6 |
| 36 | the BIOS boot partition is declared with `role Bios`, and the firmware contributes no partition | `ports.md:2081` | replaced by `storage.md` decision 11 |
| 37 | a pool `Preserve` declares partitions only as a description, each with `preserve` | `ports.md:2090` | replaced by `ownership foreign_system`, `storage.md` decision 13 |
| 38 | at most one partition of each `role` in a pool | `ports.md:2095` | |
| 39 | a configuration names an adapter by a Rust path that rustc resolves, and Igris reads no crate | `ports.md:2102` | replaced by the closed language, `adapter $grub`, `foundation.md` decision 2 |

### 3.2 Dated decisions of the owner outside the numbered lists

| Date | Content | Citation |
|---|---|---|
| 2026-09-30 | the dependencies of the initramfs, its setting `modules` and the resolution of `modules.dep` | `ports.md:1194-1198`, `ports.md:1135-1137` |
| 2026-09-30 | the identifiers of a disk and its partitions derive from the machine, the pool and the partition | `ports.md:756-758` |
| 2026-09-30, 2026-10-05 | the handoff and its behaviour | `ports.md:1247-1256` |
| 2026-09-30 | the first boot starts from a disk, never from a kernel the virtual machine loads | `ports.md:1677-1678`; `storage.md:467-471` |
| 2026-10-03 | Rust is bootstrapped from source in the chain | `ports.md:1918-1919` |
| 2026-10-06 | the record of a disk states only its serial number | `ports.md:660-662` |
| 2026-10-13 | the goal: a domain description of the system with every program behind an adapter | `ports.md:13-21` |
| 2026-10-13 | roles structure the system, and no program appears outside the adapter names | `ports.md:78-84` |
| 2026-10-13 | `preferences.(user)` and the split of system and preferences | `ports.md:235-334` |
| 2026-10-13 | a concern is defined once, an outlier per tool explicitly | `ports.md:343-351` |
| 2026-10-13 | every use of a font is a port with a fixed key, no map of fonts | `ports.md:369-377` |
| 2026-10-13 | detection is a service of the installed system | `ports.md:1548-1556` |
| 2026-10-13 | the source of the modules of the boot and another kernel | `ports.md:1150-1182` |
| 2026-10-13 | OpenRC: decision 11 of the foundation binds the code of Igris and no program an owner chooses ("igris sagt nicht, "du darfst keine software nutzen, die unsicher ist". igris sagt "mach worauf du bock hast und leb damit, wenn du deine platte gewiped hast"") | `ports.md:1398-1405` |
| 2026-10-13 | Igris searches no crate ("warum sollte igris überhaupt crates durchsuchen?") | `ports.md:2099-2101` |

### 3.3 The decisions of `machine.md`

| Decision | Content | Citation |
|---|---|---|
| 2026-10-12, 1 | a check runs in the recipe of the port that depends on the checked node | `machine.md:650` |
| 2026-10-12, 2 | every adapter is defined with `adapter!`, also one whose program has no recipe | `machine.md:653` |
| 2026-10-12, 3 | the result of the machine `qemu` is the node that yields the image | `machine.md:656` |
| 2026-10-12, 4 | an adapter implements one port and names what it uses under `needs`; the API of a port is hard typed ("nenn es api") | `machine.md:660` |
| 2026-10-12, 5 | the transpilation comes before the build, and a declaration is named by the digest of its text | `machine.md:675` |
| 2026-10-13, 1 | `values` of a port and an operation | `machine.md:686` |
| 2026-10-13, 2 | a placeholder in a name of `files` | `machine.md:690` |
| 2026-10-13, 3 | an argument of an `Option` type may be left out of a call | `machine.md:693` |
| 2026-10-13, 4 | the type of a concern with every field optional | `machine.md:702` |
| 2026-10-13, 5 | a check is no operation of an API | `machine.md:706` |
| 2026-10-13, 6 | an adapter whose steps are all calls is valid | `machine.md:709` |
| 2026-10-13, 7 | a call to a needed port with several entries stays an error; replaced by 16 | `machine.md:713` |
| 2026-10-13, 8 | an implementation may read every step, dependency and need of its own adapter | `machine.md:715` |
| 2026-10-13, 9 | two names formed from coinciding keys are `Homonym` | `machine.md:719` |
| 2026-10-13, 10 | an input of the caller and of the implementer of one name merge where their certificates match | `machine.md:721` |
| 2026-10-13, 11 | `needs` of a port with zero entries was an error; replaced by 16 | `machine.md:724` |
| 2026-10-13, 12 | the names of the contracts of `ports.md` | `machine.md:727` |
| 2026-10-13, 13 | an adapter of OpenRC may yield the scripts of its services | `machine.md:729` |
| 2026-10-13, 14 | the image takes every declaration as an input | `machine.md:737` |
| 2026-10-13, 15 | a placeholder of `files` binds the entries of a list | `machine.md:741` |
| 2026-10-13, 16 | a call to a port with entries is a call per entry, with the path `entry` | `machine.md:748` |
| 2026-10-13, 17 | the image composes the disks and calls `format` | `machine.md:760` |
| 2026-10-13, 18 | an adapter is named by a Rust path in the module `adapter` of the composition | `machine.md:771` |
| 2026-10-13, 19 | Igris reads no source of a crate, and every connection is a symbol rustc resolves | `machine.md:788` |
| 2026-10-13, 20 | the node of a port contains its adapter, the constant its path names | `machine.md:798` |
| 2026-10-13, 21 | the program binds every node from the values in memory and prints the transpilate | `machine.md:803` |
| 2026-10-13, 22 | Igris evaluates and builds the transpilate, and the commands that read crates go | `machine.md:811` |
| 2026-10-13, 23 | a setting of an adapter of the type `Certificate` or `Recipe` chooses an input | `machine.md:821` |
| 2026-10-13, 24 | an adapter is a struct that `adapter!` generates, and a port a trait | `machine.md:837` |

Decisions 18 to 24 and the macros `plugin!` and `adapter!` belong to the model in Rust, which the
closed language of the later design replaced (`foundation.md:20-29`).

### 3.4 The decisions of the later approved designs

| Decision | Content | Citation |
|---|---|---|
| foundation 1 | every component is a port, every adapter an anti corruption layer | `foundation.md:33` |
| foundation 2 | a configuration selects an adapter by its declaration read with `$`, as `adapter $linux` | `foundation.md:38` |
| foundation 3 | a request an adapter cannot express is an error that names it | `foundation.md:42` |
| foundation 4 | no file name decides what a declaration describes; only the plugins and adapters a machine names take part | `foundation.md:47` |
| foundation 5 | every generation contains the program that built it | `foundation.md:54` |
| foundation 6 | adapters depend on each other only through the dependencies of their ports, and no adapter names another | `foundation.md:57` |
| foundation 7 | Igris uses nothing of NixOS | `foundation.md:60` |
| foundation 8 | Igris uses no nixpkgs; recipes in the closed language | `foundation.md:62` |
| foundation 9 | the tree is what the composed plugins declare | `foundation.md:74` |
| foundation 10 | privileges follow `plugin.md`, and no node takes the strictest privilege of its children | `foundation.md:76` |
| foundation 11 | the language describes and programs produce; an adapter may yield what a chosen program requires | `foundation.md:78` |
| foundation 12 | a port is a concept of the operating system; the host is the environment of the program `igris` | `foundation.md:84` |
| foundation 13 | an adapter reads only its port, its settings and the data and api of the ports its port depends on, without cycles | `foundation.md:90` |
| foundation 14 | a plugin is a declaration of the closed language | `foundation.md:98` |
| foundation 15 | the closed language checks every value against its type | `foundation.md:101` |
| foundation 16 | the evaluation chooses no flavor and retains every flavor | `foundation.md:103` |
| foundation 17 | the language is no port; plugins are pinned by digest | `foundation.md:109` |
| foundation 18 | a plan is a graph of steps, each with its own action and output | `foundation.md:118` |
| foundation 19 | every program is encapsulated by the adapter of the port whose task it performs | `foundation.md:121` |
| foundation 20 | every adapter is as isolated and ignorant as it can be | `foundation.md:126` |
| foundation 21 | a plugin does nothing itself and contains no checks | `foundation.md:130` |
| foundation 22 | an adapter is one implementation among any number | `foundation.md:137` |
| foundation 23 | builds follow the dependencies of the ports, and nesting orders nothing | `foundation.md:140` |
| hardware 1 | detection is a program that yields facts, as a service and in an installer | `hardware.md:23` |
| hardware 2 | the inventory contains every fact and typed views | `hardware.md:28` |
| hardware 3 | detection is the port at `flavors.(flavor).hardware.detection`, adapter `linux_detection` | `hardware.md:31` |
| hardware 4 | every disk of a physical machine is an entry of `disks` of `system.hardware`, by role and serial number | `hardware.md:39` |
| hardware 5 | serial numbers are matched in a step of an adapter, never in a plugin | `hardware.md:44` |
| hardware 6 | after installation the storage is located by the identifiers Igris created | `hardware.md:50` |
| hardware 7 | only a relevant difference of the inventory blocks a change | `hardware.md:52` |
| hardware 8 | identifiers such as serial numbers, World Wide Names and MAC addresses are recorded in plain text | `hardware.md:54` |
| hardware 9 | the inventory is the setting `inventory` of `system.hardware`; ports read its views; the bootloader refuses a platform no pool can boot | `hardware.md:56` |
| hardware 10 | a machine names its flavors, and a flavor belongs to its machine | `hardware.md:70` |
| hardware 11 | the hardware of a virtual machine is the optional port `flavors.(flavor).virtualization.hardware`, adapter `qemu` | `hardware.md:72` |
| hardware 12 | the disks are `system.hardware`; detection, devices and virtual hardware belong to a flavor | `hardware.md:78` |
| storage 1 | everything is a pool, the port `system.storage.pools.(pool)` | `storage.md:22` |
| storage 2 | a pool names its disks by role in `disks`, a `Set<Identifier>` | `storage.md:25` |
| storage 3 | the adapter of a pool is its partition table, `gpt` then `mbr`; partitions are entries of `partitions.(partition)` with `position` and `size` | `storage.md:31` |
| storage 4 | a partition has a file system, a subpool or `ownership foreign_system` | `storage.md:59` |
| storage 5 | the first file systems are `ext4` and `vfat`, then btrfs and the subpool `zfs` | `storage.md:76` |
| storage 6 | the firmware `uefi` contributes the EFI system partition of 300 MiB at `/efi` | `storage.md:79` |
| storage 7 | the firmware boots the removable path, and Igris writes no variable of the firmware | `storage.md:94` |
| storage 8 | kernels and initramfs images live at `/boot`, and an activation removes no generation by itself | `storage.md:98` |
| storage 9 | the bootloader reads what contains `/boot` and refuses every other combination | `storage.md:110` |
| storage 10 | which firmware boots a disk is the optional port `system.storage.pools.(pool).firmware` | `storage.md:117` |
| storage 11 | the firmware `bios` contributes a BIOS boot partition of 1 MiB on GPT | `storage.md:128` |
| storage 12 | `hybrid_firmware` contributes what `uefi` and `bios` contribute | `storage.md:137` |
| storage 13 | storage of another system is left untouched, by the field `ownership` | `storage.md:141` |
| storage 14 | the field `lifetime`, `boot` or `system` | `storage.md:153` |
| storage 15 | `persistence` names the storage that receives the state of a storage reset at boot | `storage.md:158` |
| storage 16 | an owner of state declares `state_lifetime`, and its adapter states `state_paths`; no list of free paths exists | `storage.md:164` |
| storage 17 | the field `encryption`, `plaintext` or `ciphertext`; out of scope | `storage.md:170` |
| storage 18 | unlocking is the optional port `system.storage.unlocking`, one policy per machine; out of scope | `storage.md:173` |
| storage 19 | a difference is free, growing, a migration or destructive | `storage.md:178` |
| storage 20 | every transition a setting permits is an obligation of its adapter | `storage.md:181` |
| storage 21 | a transition that needs its storage unmounted runs in the initramfs of the next boot | `storage.md:186` |
| storage 22 | the name of every setting contains a noun, and a choice is an enumeration | `storage.md:190` |
| storage 23 | composing a disk is the port `system.storage.disks` | `storage.md:194` |
| storage 24 | the root is the setting `root` of `system.storage` | `storage.md:201` |

## 4. The comparison with CymenixOS

The ports of CymenixOS are the directories below `src/adapter/system` and `src/adapter/flavors`
whose `default.nix` declares `port {`: 16 below `system` and 55 below `flavors`, `flavors`
itself among them. A port without `presence` is an `Option`
(`src/core/module_system/port/default.nix:8`).

### 4.1 Every decided port of Igris and its counterpart

| Igris | CymenixOS | Differences |
|---|---|---|
| `system` with `identity` | none; `src/adapter/system` has no `default.nix` | no identity of the machine, so no identifier derives from one |
| `system.hardware` with `disks` | missing in `src`; `docs/ARCHITECTURE.md` lists `system.hardware.disks` | the pool names the role `system` that nothing declares; no serial number; `docs/ARCHITECTURE.md` makes `disks` a port below `hardware` and names the field `serial`, where Igris makes `disks` a setting of `system.hardware` and names the field `serial_number` |
| `system.users` with `root`, `(user)` and `system.groups.(group)` | `system.users` (`account_database`), required | one setting `accounts`, a map of `login` with `password_file`, `shell` as a package and `groups` (`src/core/login/default.nix`); no `root`, no uid, no primary group, no home, no description, no declared groups, a file of the password instead of a hash, and no account database as files of the port |
| `system.storage` | missing; `src/adapter/system/storage` is a scope | the root is the file system whose `mount_point` is `/`, which each adapter of a file system recognises itself; no setting `root`, no `root.identifier` and no `root.filesystem` |
| `system.storage.pools.(pool)` | `system.storage.pools` (`gpt`), entry `pool` | `disks` a list of text matches the roles; partitions as a port below matches the later design; no dependency on the firmware, the hardware or the virtual hardware; an `interface` of `disks`, `partitions` and `devices` instead of the files of the tables and the layout; no `mbr`; no `ownership` |
| `system.storage.pools.(pool).firmware` | missing in `src`; `docs/ARCHITECTURE.md` lists it with `bios` and `uefi` | the firmware is the port `system.hardware.firmware.platform`, a fact of the machine, where Igris states the boot method of the disks of a pool |
| `system.storage.pools.(pool).partitions.(partition)` | `system.storage.pools.partitions`, entry `partition` | `position`, `size` and `encryption` match `storage.md` decisions 3 and 17; `purpose`, `data` or `bios_boot`, has the role of `role` of `ports.md` decision 36 under another name and without `Efi`, and the later design has no such field; `ownership`, `lifetime` and `persistence` are missing |
| `...partitions.(partition).filesystem` | `system.storage.pools.partitions.filesystem` (`btrfs`, `ext4`) | `mount_point` an optional text where Igris requires a `Path`; an extra setting `options` at the port where Igris makes a feature of one file system a setting of its adapter; no `vfat`; no value `kind`; an `interface` of `format`, `device`, `mount_point` and `subvolumes`; it depends on the pool, the partitions and the unlocking, the later plugin on the partition, the pool, the bootloader, the users and the init |
| `...partitions.(partition).subpool` | `system.storage.pools.partitions.subpool` (`lvm`) | Igris states the volumes as the setting `volumes`, a map of records; CymenixOS makes `volumes.(volume)` a port with a port `filesystem` of its own, and adds the setting `name` |
| `system.storage.disks` | missing in `src`; `docs/ARCHITECTURE.md` lists it with `image` and `optical_image` | the disk image is composed by `src/adapter/platform/linux/disk_image`, outside the tree of ports |
| `system.storage.unlocking` | `system.storage.unlocking` (`cryptsetup`) with `factors.(factor)` | the key matches; Igris leaves its content out of scope |
| `system.startup.bootloader` | `system.startup.bootloader` (`grub_bios`, `grub_libreboot`) | settings `menu.timeout` with the default 5 and `files.directory` and `files.mount_point`, where `ports.md` proposed `timeout` without a default and the later plugin has none; no dependency of the port, where Igris depends on the pools, the firmware, the kernels, the initramfs images and `flavors`; an `interface` of `menu`, `files` and `installation` instead of the operations per boot method; one adapter per program and firmware, where Igris has one adapter per program, `grub`, for every boot method |
| `flavors` | `flavors`, entry `flavor`, collection `default_flavor` | matches the later plugin |
| `startup.kernel` | `flavors.startup.kernel` (`linux`) | no setting `parameters` at the port, where `ports.md` decided it, so the parameters are `adapters.linux.parameters`; no value `interface`; modules reach it as contributions from other adapters, where Igris lets only the adapter of the kernel derive them from facts of other ports |
| `startup.initramfs` | `flavors.startup.initramfs` (`cpio`) | the setting `modules` with `start` and `demand`, lists of names of modules of Linux, at the port, which decision 6 removed; the adapter `qemu` contributes `virtio_pci` and `virtio_blk`, a knowledge Igris gives the adapter of the kernel alone; it depends on the kernel alone; it receives early steps that an executor in the archive runs |
| `startup.handoff` | missing | the executor in the archive runs `switch_root` and starts the init (`docs/ARCHITECTURE.md`, "The initramfs") |
| `startup.init` | `flavors.startup.init` (`runit`) | an `interface` with the text `program`; services arrive as contributions the port receives, where `ports.md` has the services call `supervise` and the later plugin has the init depend on the ports of its services |
| `base.userland` | missing in `src`; `docs/ARCHITECTURE.md` lists it with `busybox` | `base.hierarchy` composes the programs of the generation instead |
| `base.logging` | missing in `src`; `docs/ARCHITECTURE.md` lists it with `svlogd` | where a service logs is a field of `Service` (`docs/ARCHITECTURE.md`, "Services") |
| `session.login` | `flavors.session.login` (`agetty`) | an `Option` where Igris requires it; the setting `terminals` with the default `[ "tty1" ]`, where `ports.md` proposed `consoles` without a default; the adapter `agetty`, a proposal in `ports.md:1539-1541`, where `busybox` was decided |
| `hardware.detection` | missing | no inventory and no detection |
| `hardware.devices` | `flavors.hardware.devices` (`eudev`) | an `Option` where Igris requires it; `eudev` where `mdev` was decided; the firmware of the devices is a port of its own, `flavors.hardware.firmware.devices`, where Igris derives it from the inventory |
| `virtualization.hardware` | `flavors.virtualization.hardware` (`qemu`) | no setting `disks` with sizes and no `memory_size`; the adapter contributes modules and a parameter of the kernel |
| `network` | the scope `flavors.network` with 8 ports | Igris has one port with the name of the machine, the connections by the role of an interface, the resolution of names and the proxy; CymenixOS splits connection, resolution, discovery, firewall, remote shell, time, tunnels and the private network, and retains the host name in `identity.host_name` |
| `services.(service)` | `flavors.services.programs.(program)` (`plan`) | an extra level `programs` |
| `preferences.(user)` | missing | no level for what a user prefers; the ROADMAP gives an account a configuration of its own instead |
| the concerns | `display.fonts`, `identity.locale`, `identity.time_zone`, `identity.console` | fonts as names of families in one port, where every use of a font is a port whose adapter is the family; the layout of the keyboard as a setting of the console, where it is the concern `input`; locale and time zone as ports, where they are the concern `region` |

### 4.2 Every port of CymenixOS and its counterpart

| CymenixOS port (adapters) | Igris counterpart | Status | Differences |
|---|---|---|---|
| `system.hardware.firmware.platform` (`bios`, `libreboot`) | the view `platform` of the inventory, and the boot method at `system.storage.pools.(pool).firmware` | decided | a fact of the machine as a port with adapters, where Igris records it by detection and lets the bootloader refuse a mismatch (`hardware.md` decision 9) |
| `system.hardware.model` | none; a device is a role and an identifier | none | |
| `system.hardware.processor` (`amd`, `intel`) | the view `processors` of the inventory, from which the microcode follows | decided | a vendor chosen by hand, where Igris derives it (`hardware.md` decision 9, `ports.md:217-220`) |
| `system.startup.bootloader` | `system.startup.bootloader` | decided | see 4.1 |
| `system.storage.persistence` (`bind_mount`) | `persistence` of a partition, `state_lifetime` and `state_paths` of the owner of the state | later design | a list of paths in one port, where Igris configures a path only at the port that owns it (`storage.md` decision 16) |
| `system.storage.pools` | `system.storage.pools.(pool)` | decided | see 4.1 |
| `system.storage.pools.partitions` | `system.storage.pools.(pool).partitions.(partition)` | later design | see 4.1 |
| `system.storage.pools.partitions.filesystem` | the same key | decided | see 4.1 |
| `system.storage.pools.partitions.subpool` | the same key | later design | see 4.1 |
| `system.storage.pools.partitions.subpool.volumes` | the setting `volumes` of the subpool | later design | a port where Igris has a setting |
| `system.storage.pools.partitions.subpool.volumes.filesystem` | the field `mount_point` of a `Volume` | later design | a port where Igris has a field |
| `system.storage.shares` (`nine_p`) | none | none | |
| `system.storage.swap` (`linux`) | none | none | |
| `system.storage.unlocking` (`cryptsetup`) | the same key | later design, out of scope | |
| `system.storage.unlocking.factors` (`passphrase`, `key_file`) | none; the strategies wait for encryption | none | |
| `system.users` | `system.users` | decided | see 4.1 |
| `flavors` | `flavors` | decided | see 4.1 |
| `flavors.audio.server` (`pipewire`) | `session.audio` | proposed | below `audio` where Igris writes it in the session, as a preference of a user |
| `flavors.audio.speech_synthesizer` | none | none | |
| `flavors.base.hierarchy` (`linux`) | the properties of every system and the image of the machine | decided | a port of a flavor, where the hierarchy is a property of every system and no choice of a flavor (`foundation.md:364-392`); its adapter word names the platform, not a program |
| `flavors.base.shells.(shell)` (`zsh`) | `session.shell` | proposed | a placeholder of shells below `base`, where Igris has one role of the session that a user prefers |
| `flavors.base.manual_pages` (`man_db`) | none | none | |
| `flavors.base.userspace_file_systems` (`fuse`) | none | none | |
| `flavors.display.fonts` (`fontconfig`) | `appearance.fonts.text`, `.monospace`, `.symbols` | decided form, proposed keys | one port whose settings name families as text, where every use is a port whose adapter is the family |
| `flavors.display.manager` (`greetd`, `sddm`) | `session.greeter` | proposed | |
| `flavors.display.portals` (`xdg_desktop_portal`) | none | none | |
| `flavors.display.sessions.(session)` (`hyprland`) | `session.desktop` | proposed | a placeholder of sessions, where Igris has one role with the roles `panel`, `launcher`, `notifications` and `lock` below it, chosen per user |
| `flavors.display.settings` (`dconf`) | none | none | the store of settings of one family of programs |
| `flavors.hardware.devices` | `hardware.devices` | decided | see 4.1 |
| `flavors.hardware.firmware.devices` (`linux_firmware`) | part of `hardware.devices`, derived from the inventory | decided | |
| `flavors.hardware.graphics.(device)` (`mesa`) | `hardware.graphics` | proposed, open | a placeholder of devices |
| `flavors.hardware.peripherals.input.remapping` (`xremap`) | none; `input` is a concern | none | |
| `flavors.hardware.peripherals.printing` (`cups`) | `services.printing` | proposed | below the hardware where Igris writes it among the services |
| `flavors.hardware.peripherals.removable_storage` (`udisks`) | none | none | |
| `flavors.hardware.peripherals.scanning` (`sane`) | none | none | |
| `flavors.hardware.processor.frequency_scaling` (`auto_cpufreq`) | `base.power` | proposed | Igris reads tlp, thermald and auto-cpufreq as adapters of the role of the power (`ports.md:212-216`) |
| `flavors.hardware.processor.thermal_management` (`thermald`) | `base.power` | proposed | as above |
| `flavors.hardware.radio.bluetooth` (`bluez`) | a service of the system | proposed | the split names the stack of Bluetooth among the services of the system (`ports.md:315`) |
| `flavors.identity.console` (`kbd`) | `session.console` | proposed | the layout of the keyboard is its setting, where Igris reads it from `input` and the font from `appearance` |
| `flavors.identity.host_name` (`linux`) | `hostname` of `network` | proposed | |
| `flavors.identity.locale` (`glibc`) | `region` | proposed | a port with `language_tag` as text, where the language is a typed value of a concern |
| `flavors.identity.time_zone` (`tzdata`) | `region` | proposed | as above; the time zone a user reads is a preference |
| `flavors.network.connection` (`networkmanager`) | `network` | proposed, later plugin | see 4.1 |
| `flavors.network.names.discovery` (`avahi`) | none | none | |
| `flavors.network.names.resolution` (`openresolv`) | part of `network` | proposed | |
| `flavors.network.protection.firewall` (`nftables`) | the firewall of the system in the split; `flavors.(flavor).firewall` in an example | proposed | `options.md:232-256` shows a firewall with `nftables` as an example that is no plugin of Igris |
| `flavors.network.remote.shell` (`openssh`) | `services.remote` | proposed | below the network where Igris writes it among the services |
| `flavors.network.time.synchronization` (`chrony`) | `base.time` | proposed | the default servers `0.nixos.pool.ntp.org` to `3.nixos.pool.ntp.org`, where Igris states no default |
| `flavors.network.tunnels.(tunnel)` (`wg_quick`) | none | none | |
| `flavors.network.virtual_private_network` (`mullvad`) | none | none | |
| `flavors.package_store` (`nix`) | none; Igris has no store | none | |
| `flavors.security.authentication.factors.(factor)` | none | none | |
| `flavors.security.authentication.methods.(method)` (`u2f`, `yubico`) | none | none | |
| `flavors.security.authentication.stack` (`linux_pam`) | none | none | |
| `flavors.security.authorization` (`polkit`) | none | none | |
| `flavors.security.certificate_authorities` (`cacert`) | none | none | |
| `flavors.security.keyring` (`gnome_keyring`) | none | none | |
| `flavors.security.privilege_elevation` (`sudo`) | none | none | |
| `flavors.security.secrets` (`sops`) | none; secrets are out of scope with encryption | none | |
| `flavors.security.tokens.hardware_token` (`yubikey`) | none | none | |
| `flavors.security.tokens.smart_card` (`pcscd`) | none | none | |
| `flavors.services.message_bus` (`dbus`) | the bus of messages a desktop needs; whether it is a role is open | proposed, open | |
| `flavors.services.programs.(program)` (`plan`) | `services.(service)` | decided | see 4.1 |
| `flavors.services.task_scheduler` (`snooze`) | none | none | |
| `flavors.session.account_services` (`turnstile`) | none | none | |
| `flavors.session.login` | `session.login` | decided | see 4.1 |
| `flavors.session.registry` (`elogind`) | `session.seat` | proposed | the owner stated on 2026-11-30 that this port was never approved |
| `flavors.startup.init` | `startup.init` | decided | see 4.1 |
| `flavors.startup.initramfs` | `startup.initramfs` | decided | see 4.1 |
| `flavors.startup.kernel` | `startup.kernel` | decided | see 4.1 |
| `flavors.virtualization.hardware` | `virtualization.hardware` | decided | see 4.1 |

### 4.3 Differences of the mechanism

| Igris | CymenixOS |
|---|---|
| an adapter reaches another port through the operations of the api of the ports its port depends on, and nothing provides anything (`machine.md` decision 4 of 2026-10-12, `foundation.md` decision 6) | an adapter returns typed contributions to the ports it names as `receivers`, and the adapter of the receiving port translates them (`docs/ARCHITECTURE.md`, "The assembly") |
| adapters depend on each other only through the dependencies of their ports (`foundation.md` decision 6) | an adapter has dependencies of its own, as `grub_bios` on `system.hardware.firmware.platform` |
| an adapter names its port by its plugin and its name, so a change of the tree changes no adapter (`foundation.md:191-193`) | an adapter reaches its port as `ports.system.startup.bootloader`, a path that repeats the key, so a move of a key changes every adapter that names it |
| a port yields `files`, `values` and the results of operations | a port yields one `interface`, a structure of values |
| a port and a setting state a privilege, `System` or `Owner` (`plugin.md:264-275`) | a port states the marker of the machine, and a configuration has one authority, as section 4.6 compares |
| one configuration of the machine contains `system`, `flavors` and `preferences` | a configuration of the machine and one configuration per account |

### 4.4 The decisions of the ROADMAP of CymenixOS that conflict with the design of Igris

| ROADMAP of CymenixOS | Design of Igris |
|---|---|
| (owner, 2026-11-30) `root` is knowledge of an adapter and never appears in the domain: "root ist adapter wissen und hat nichts in der domain verloren. auch das haben wir schon zig mal festgelegt." | the documents of Igris name root in the domain in the six locations of section 4.5, among them the decided object `system.users.root` (`ports.md:521-529`); the decision overrides each of them for CymenixOS |
| (owner, 2026-11-30) the port `system.hardware.firmware.platform` exists with the adapter `libreboot`, and `grub_libreboot` depends on it | the firmware a machine booted through is the view `platform` of the inventory, and the firmware that boots a disk is the port `system.storage.pools.(pool).firmware` (`hardware.md` decision 9, `storage.md` decision 10) |
| (owner, 2026-11-30) `grub_bios` is the second adapter of `system.startup.bootloader`, with a firmware adapter `bios` | the adapter is named for its program, `grub`, and serves every boot method (`ports.md:1093-1094`, `storage.md:360-378`); `bios` is an adapter of the firmware of a pool, not of a platform of the machine (`storage.md` decision 10) |
| (owner, 2026-11-29) where the domain allows it, a port takes several adapters at once, as the editors `zed`, `vscode` and `neovim` of one user, and the location `[dyn Port]` takes any number | a node selects exactly one adapter (`machine.md:217-218`), several adapters exist only as entries of a placeholder, and the editor of text is one role whose adapter a user prefers (`ports.md:148-160`) |
| (owner, 2026-11-29) a machine has two roots, `system` and `flavors.(flavor)` | `preferences.(user)` is a level of its own beside `system` and `flavors` (`ports.md:274-275`) |
| (owner, 2026-11-29) the environment of a user is declared by the machine or belongs to the user; every configuration belongs to a user, and a configuration has exactly one authority | one configuration of the machine states the preferences of every user, with the privilege `Owner` on their nodes (`ports.md:235-297`, `foundation.md:318-332`) |
| (owner, 2026-11-30) the port of direnv is `environment.shell.project_variables` | no root `environment` exists; the owner stated the same day that this root was never approved |
| (owner, 2026-11-29) what NixOS merges becomes typed contributions an adapter returns for the port they are meant for | an adapter calls operations of the api of the ports its port depends on, and nothing provides anything (`machine.md:660-674`, `foundation.md` decision 6) |
| (owner, 2026-11-29) the tree of "The machine" of `docs/ARCHITECTURE.md` is accepted for now | the keys of section 4.2 that differ, among them `display.*`, `identity.*`, `audio.server`, `network.remote.shell`, `base.hierarchy`, `session.registry` and `services.programs`; the owner stated on 2026-11-30 that the approved design of the tree is the one the documents of Igris state |
| (owner, 2026-11-29) `elogind` is an adapter of the port `session_registry` | the seat is the proposed role `session.seat` with seatd, and whether elogind counts as systemd is a question of the owner (`ports.md:1822-1826`); the owner stated on 2026-11-30 that `session.registry` was never approved |
| (owner, 2026-11-30) the login is the port `flavors.(flavor).session.login`, and the actions of a session go through it | the login is the login at the console; the lock is a role below the desktop, the actions of the power are `base.power`, and the halt is an operation of the init the power calls (`ports.md:1381-1382`, `ports.md:1808-1813`, `ports.md:1868-1872`) |
| (owner, 2026-11-29) Brave is the part `brave` of the adapter `chromium`, and its setting `distribution`, `chromium` or `brave`, chooses the package | the word of the adapter is the only word of a configuration that names a program (`ports.md:90-92`), and a program as a value is refused (`ports.md:221-223`); a chosen input of an adapter is a setting of the type `Certificate` or `Recipe` (`machine.md` decision 23 of 2026-10-13) |
| (owner, 2026-11-29) the entries of `/usr` remain links into the store | Igris has no store, and every file is a real copy, never a link into a store (`foundation.md:377-380`) |
| (owner, 2026-11-29) the rewrite stays on Nix and nixpkgs | Igris uses no nixpkgs (`foundation.md` decision 8); the ROADMAP leaves nixpkgs later through Sous |

The other decisions of the ROADMAP agree with the design of Igris or concern what Igris does not
treat: a port for every concept without `enable`, systemd leaving completely, the domain of any
machine, the Filesystem Hierarchy Standard, a disk by its role and serial number, the form of the
plugins, the two roots of `system` and `flavors` with their lifecycles, and the requirements of
pools over several disks, a boot volume that grows and an unlock from afar.

### 4.5 Root in the documents of Igris

The owner decided on 2026-11-30: "root ist adapter wissen und hat nichts in der domain verloren.
auch das haben wir schon zig mal festgelegt." `docs/ROADMAP.md` records it as "`root` is
knowledge of an adapter and never appears in the domain". So root appears in no port, no setting
and not in the core: the domain knows only the authority of the machine, and an adapter such as
`account_database` knows that Linux realizes it as root. Every location below names root in the
domain, differs from that decision, and is overridden by it for CymenixOS.

| Location in Igris | What it states | Status there |
|---|---|---|
| `ports.md:521-529`, and the plugin `crates/plugins/system/users/plugin/src/lib.rs` at `f4a8a3d5` | `system.users.root`, a required object of privilege `System`, "The superuser of the system, with the uid 0", with `group Name = root` and `home Login = "/root"` | decided on 2026-10-13 as the plugin of that day |
| `ports.md:583` | "Root retains its block of today without `shell` in the same way." | proposed |
| `foundation.md:326` | "Root acts with `System`", in the enforcement of the privileges by the command line | approved design |
| `plugins/system/users/default.dsl` | the description of the port `system.users`, "The users of the system, root and every user beside it." | approved form of the plugins |
| `options.md:35-37`, `language.md:483-487` | `system.users.root` as the example of a port below `system.users` and of the rule of the fewest placeholders | examples, no approval recorded |
| `checks.md:49-50` | the rules "a user other than `root` with the uid 0" and "`root` included" | no approval recorded; the check itself is a step of the adapter of `system.users` |

The later state of Igris already moves the account root out of the port: the plugin of
`system.users` declares no node `root`, and its adapter `account_database` alone writes root with
the identifier 0, the group 0, the home `/root` and a locked password
(`plugins/system/users/account_database/README.md`). Only the description of the port and the
pages above still name it.

**Where it was decided before.** No document of Igris records an earlier decision that root is
knowledge of an adapter. A search of all 619 commits of Igris for the German words of the decision,
"adapter wissen", "nichts in der domain" and "root ist", finds nothing, and a search for
`system.users.root`, "superuser", "Root acts with" and "uid 0" finds only the locations above and
their earlier versions. The earlier statements are in CymenixOS: `docs/ROADMAP.md`, owner,
2026-11-29, "Refined the same day: that root administers the machine is knowledge of Linux, not of
the core", and the entry after it, "how a system realizes it, such as root as the administrator on
Linux, lives in the adapters of that system"; and `src/core/authority/README.md`, "How a platform
realizes the authority of the machine, such as root on Linux, is knowledge of its adapters."

### 4.6 The privileges of Igris, the authority of CymenixOS and its permissions

The privileges of Igris and the authority of CymenixOS answer one question, who may change a
value of the configuration. The permissions of CymenixOS answer another, what a principal may do
while the machine runs.

| Question | Igris, the privileges | CymenixOS, the authority |
|---|---|---|
| what decides | `Privilege { System Owner }` on every port and every setting (section 1.6) | the authority of a configuration, `machine` or `account <name>` (`src/core/authority/default.nix`); a configuration has exactly one authority (`docs/ROADMAP.md`, owner, 2026-11-29) |
| granularity | a node and a setting; a setting may be stricter than its port (`plugin.md:270-275`) | a port, through its markers; a setting has no authority of its own |
| how a node receives it | the privilege its plugin states, or the privilege of the nearest node above | every port states `markers = [ core.authority.machine_marker ]` anew; all 71 ports below `system` and `flavors` state it, and none states `account_marker` |
| the check | the command line, at the change of a value (`foundation.md:325-332`) | `src/core/composition/default.nix` refuses a port below the `machine_roots`, `system` and `flavors`, that states the marker of an account, an authority mismatch, or no marker, an authority absence; `src/application/machine_assembly/default.nix:10` runs it on every tree |
| the nodes of a user | the entries of `system.users.(user)` and `preferences.(user in $users::User)` belong to their user, who changes them with `Owner` (`foundation.md:327-330`) | no node of the tree belongs to an account; the authority of an account reaches only an environment, a root of the tree the owner never approved (`docs/ROADMAP.md`, owner, 2026-11-30) |
| who acts with the highest authority | the administrator with `System`, every other user with `Owner` alone (the word root there is overridden, section 4.5) | the accounts with the grant `machine_authority.act` and its conditions (`docs/ARCHITECTURE.md:808-810`); which authority a process has is answered by a driven port whose adapter for Linux reads the effective uid (`docs/ROADMAP.md`, owner, 2026-11-29), and `src` has no such port yet |
| the record | the manifest records the privilege of every node (`foundation.md:336-351`) | the manifest records the adapter, the digest of the settings and the cost of every change (`docs/ARCHITECTURE.md`, "The assembly") |

The two markers match the two values of `Privilege` at the level of a port, `machine_marker` with
`System` and `account_marker` with `Owner`. Beyond that the designs differ in three ways. Igris
retains both privileges in one tree and one configuration, so a user owns nodes inside the
configuration of the machine, while CymenixOS gives each authority a configuration of its own and
reserves the whole tree for the machine. Igris inherits a privilege down the tree and lets a
setting be stricter than its port, while CymenixOS states the marker on every port and knows no
authority of a setting. Igris ties the ownership of a node to the entry of a declared user, while
CymenixOS has no `preferences` and no port with the marker of an account, so an account owns
nothing in the tree today.

`src/core/permission` is a different concept: "Authority states who decides a configuration. A
permission states what a principal may do while the machine runs." (`docs/ARCHITECTURE.md:726-727`).
It knows a resource with its kind and its owner, the actions of a kind, the conditions `presence`,
`origin_seat`, `origin_network`, `authentication`, `conjunction`, `disjunction` and `negation`,
grants, roles, escalations with their acknowledgement, and the authorization of every account
(`src/core/permission/README.md`). The port `flavors.(flavor).security.authorization`, with the
adapter `polkit`, takes it as its settings, and the platform translates its grants into groups,
device rules, rules of polkit, sudo, capabilities and access lists (`docs/ARCHITECTURE.md:724-810`).
Igris has no counterpart: its privileges decide who changes a value of the configuration, never
what a process may do at runtime. The only rights at runtime Igris names are proposals: who may
use a kind of device is a group of `system.groups` (`ports.md:1615-1616`), and the seat decides
who may use the display and the input devices of a seat (`ports.md:1822-1826`). The two concepts
meet in one location of CymenixOS, the grant `machine_authority.act`, where a grant of runtime
decides who acts with the authority of the machine; in Igris the account the command line runs as
decides that.

## 5. Open points for a migration of CymenixOS

1. **The later pages against `ports.md`.** `storage.md` brings back `system.storage.disks`, a
   firmware that contributes the EFI system partition and the BIOS boot partition, and the root as
   a setting of `system.storage`, each the opposite of decisions 17, 31, 32, 35 and 36, without
   naming them. The plugins drop `identity`, `parameters` of the kernel, the operations `bios` and
   `uefi`, and `root` and `(user)` of the users. The owner states which of the two binds
   CymenixOS for each.
2. **The boot partitions.** CymenixOS declares the BIOS boot partition with `purpose`, as
   `ports.md` decision 36 does with `role`, while the later design lets the firmware contribute it
   and refuses a field that marks it. Which form, and the values of the field, are open.
3. **The firmware.** Whether `system.hardware.firmware.platform` stays a port beside the firmware
   of a pool, and where Libreboot, a payload in the flash, fits the boot methods `Bios` and
   `Uefi`, which Igris never names.
4. **The handoff, the userland, the logging and the detection**, four decided required ports that
   `src` lacks, and whether the executor of the initramfs is an adapter of the handoff.
5. **The users.** Root leaves the domain by the decision of 2026-11-30, so what remains open is
   the shape of `system.users` with `(user)` and `system.groups.(group)`, the uid, which
   `docs/ARCHITECTURE.md` allocates as state, whether the shell leaves the account for the role
   `session.shell`, and how the privileges of section 1.6 and the authority of section 4.6 become
   one model.
6. **The preferences.** How `preferences.(user)` meets the configuration of an account with its
   own authority, and how the session of each user reaches the greeter, which `ports.md:336-341`
   leaves open.
7. **The keys of the concerns.** The keys and settings of `appearance`, `region`, `input` and
   `accessibility`, the record `Palette`, the leaf types of a language, the formats, a time zone and
   a layout, and `Scale`, all proposed; and which type states a kind of content for the default
   applications.
8. **The roles of a desktop.** The fields of `Display`, the actions of `bindings` every adapter
   honours, how an integrated desktop answers for the roles it fills, the library of the devices
   (decision 27, due once the desktop arrives in M5), the bus of messages and whether it is a role,
   and whether elogind counts as systemd.
9. **The network.** One port `network` against the eight ports of CymenixOS, the fields of
   `Connection`, the types of an address, the name of the plugin of `system.hardware`, and the
   credentials of a user for a wireless network.
10. **The services and applications.** The fixed keys of well-known services beyond `remote` and
    `printing`, the full list of the roles of `applications`, and the location of the many ports of
    CymenixOS that Igris never treats: security, the package store, tunnels, shares, swap, portals
    and the settings of programs.
11. **The bootloader.** Whether a timeout of zero means no menu, its default, and the generations
    in the menu, deferred to phase 4 by decision 23, which M4 of CymenixOS needs now.
12. **Encryption and unlocking**, out of scope in Igris, which M7 of CymenixOS needs, with the
    strategies of `system.storage.unlocking`.
13. **Persistence.** `system.storage.persistence` as a list against `state_lifetime` and
    `state_paths` at the port that owns the state, and the operation `state_persistence` of the
    init.
14. **The kernel.** Whether the modules of the boot follow from the facts of other ports alone, as
    decided, which removes `modules` of the initramfs and the contributions of module names by
    `qemu`, and whether `parameters` returns to the port.
15. **The directories of every root**, between the userland, the init and the file system of the
    root (`ports.md:1433-1434`), against `base.hierarchy`.
16. **The removal of generations.** `docs/ARCHITECTURE.md` lets a transition remove the oldest
    generations by a rule `retention`, while `storage.md` decision 8 removes no generation by itself.
17. **The adapter of a configuration chosen input.** Whether a port may prescribe a chosen input to
    every adapter, and whether a stricter mode for a `Recipe` is needed (`machine.md:281-282`,
    decision 23).

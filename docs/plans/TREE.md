# The tree of ports: plan

**Goal:** Every port and every adapter lives in the one tree `src`, in the form that
`docs/ARCHITECTURE.md` and the decisions of 2026-11-29 in `docs/ROADMAP.md` state: a port is a
directory at its key, its adapters are the directories directly beneath it, a configuration states
nodes with the settings of their port, `adapter` and `adapters`, and a machine has the roots
`system` and `flavors.(flavor)`. At the end nani runs in this form, first in a virtual machine
with its secrets, LUKS and btrfs, then on its hardware.

This is a working note. It decides nothing; the binding documents do.

## Global Constraints

- `CLAUDE.md`, every file directly in `docs`, and the `README.md` beside every module touched bind
  every task. Every rule of `docs/STYLE.md` binds literally and everywhere, and nothing is laid
  flat.
- The code below `src/core` and `src/application` reaches `builtins` alone, so the walk of `src`, which
  reads directories, belongs to the platform, and the core receives the tree as a value.
- No shim, no alias of a moved name, no old form beside the new one. A phase ends with the gates
  that `docs/GATES.md` names for its change at exit code 0.
- Foreign code moves with its adapter into `foreign_code` beside it, unchanged.
- No tool a machine uses today is swapped. Nothing knows systemd, and no path of NixOS exists.

## The form in Nix

### The walk of `src`

A platform walks one or more directories `src`, the one of CymenixOS and the one of every consumer,
with `builtins.readDir` through `builtins.genericClosure`, and merges them: a consumer adds ports and
adapters, and a name both define is an error. The walk lives in `src/platform/tree`, since the core
reads no directory, and yields one value, the directories by their names, each with its
declaration, a port, an adapter or nothing for a scope, and its children. Every declaration
receives `core`, `ports` and the platform arguments, so an adapter names its port as
`ports.system.storage.pools` and a port its dependencies the same way. `ports` is the tree with the
port record at the path of every port, and a child named like a field of a port record is an
error of the tree.

### A port

```nix
port {
  entry = "pool";
  adapter_cost = cost.migration;
  presence = presence.required;
  dependencies = {disks = type.adapter ports.system.hardware.disks;};
  settings = structure.closed "pool" {disks = structure.field (type.list type.text) {default = [];};};
  collection = structure.closed "pools" {};
  interface = structure.closed "pool interface" {partition_tables = structure.field (type.list type.text) {};};
}
```

The key of a port follows from its directory. A port with `entry` has one node for every entry a
configuration names, and its key ends in the placeholder, `system.storage.pools.(pool)`; the
directories beneath it are below the placeholder. `collection` is the structure of the settings
the configuration states beside the entries, such as `default_flavor`, and a setting of the type
`type.entry` admits exactly the names of the entries. A port without `entry` has one node at its
key. `presence.required` makes the node, or at least one entry, required wherever the key above
it is stated; `presence.optional` lets a configuration leave it out.

### An adapter

```nix
adapter {
  port = ports.system.storage.pools;
  name = "gpt";
  settings = structure.closed "gpt" {alignment = structure.field type.text {default = "1MiB";};};
  receivers = [ports.flavors.startup.initramfs];
  implementation = {node, settings, collection, entries, dependencies, contributions}: {
    interface = {partition_tables = [];};
    contributions = [];
  };
}
```

An adapter lives directly beneath its port, and a `port` that is not the port of its parent
directory is an error of the tree. `node` is the filled settings of the port at this node,
`settings` the filled settings of the adapter from `adapters.<name>` of the node, `collection` the
filled settings of the collection, and `entries` the names of the entries on the path of the node,
such as `{flavor = "gaming";}`.

### A configuration

A configuration is a set nested by the keys of the tree. A node states the settings of its port,
`adapter`, the name of the adapter it selects, `adapters`, the settings of each adapter of its port
under its name, and the keys below it. A collection states its settings and its entries by their
names.

```nix
{
  system.storage.pools.system = {
    adapter = "gpt";
    disks = ["system_disk"];
    adapters.gpt.alignment = "1MiB";
  };
  flavors = {
    default_flavor = "desktop";
    desktop.startup.kernel.adapter = "linux";
    gaming.startup.kernel.adapter = "cachyos";
  };
}
```

| Error | When |
|---|---|
| `key_absence` | a key that no port and no scope of the tree declares |
| `missing_field` | a required node, entry or setting without a default left out |
| `adapter_absence` | an `adapter` or a name below `adapters` that no adapter of the port has |
| `entry_collision` | an entry named like a setting of its collection, or like `adapter` or `adapters` |
| `type_mismatch`, `unknown_field` | a setting against the structure of its port or its adapter, as today |

A setting of the type `type.configuration` names a root of the tree, such as `environment`, and
the machine assembly assembles its value with that root and hands the outcome to the
implementation instead of the configuration, as the environment an account declares.

### Factors

A factor of an authentication is an entry with its adapter, such as
`system.storage.unlocking.factors.(factor)` with the adapters `passphrase` and `key_file`, and a
policy names the factors of its collection by their entries:
`authentication.disjunction [(authentication.factor "key") (authentication.factor "phrase")]`. An
adapter is never a value inside a setting, so the selection of the old form is gone.

### The assembly

1. Every node is an instance: its key with the names of its entries filled in, such as
   `flavors.gaming.startup.kernel`, and its entries, such as `{flavor = "gaming";}`. A node without
   an adapter has no implementation, and only ports that have nothing to implement, such as
   `flavors`, have none.
2. A dependency resolves to the instances of its port whose entries agree with the entries of the
   dependent on every placeholder both have. `type.adapter` takes exactly one, `type.option` none
   or one, `type.list` every one, and `type.map` every one under the names of the entries the
   dependent lacks, so the bootloader of `system` reads `kernels.gaming`. `type.collection` reads
   the settings of a collection and the settings of every entry under its name, and
   `type.option (type.collection P)` reads it where the configuration states it and is nothing
   where it does not.
3. A contribution reaches every instance of its receiver whose entries agree in the same way, so a
   contribution of `system` reaches its receiver in every flavor.
4. The order, the cycles and the checks of contributions and interfaces stay as they are.
5. The manifest records every instance with its adapter, the digest of its settings and its
   costs. It follows from the checked configuration alone, so every implementation receives it
   and writes it into its generation, and the assembly runs once. Every implementation also
   receives `context`, such as `context.account = {name; home;}` in an environment.

## The ports today and their keys

| Port today | Key | Adapters |
|---|---|---|
| `startup.bootloader` | `system.startup.bootloader` | grub_libreboot |
| `hardware.processor` | `system.hardware.processor` | intel |
| `hardware.model` | `system.hardware.model` | the adapters a machine brings itself |
| `storage.file_system`, `storage.volume_manager`, `storage.encryption` | `system.storage.pools.(pool)`, `...partitions.(partition).filesystem`, `...subpool`, the setting `encryption`, `system.storage.unlocking` | gpt, btrfs, ext4, nine_p, lvm, cryptsetup |
| `storage.swap` | `system.storage.swap` | linux |
| `storage.persistence` | `system.storage.persistence` | bind_mount |
| `identity` | `system.accounts.(account)` and `flavors.(flavor).identity.host_name` | account_database, linux |
| `startup.kernel` | `flavors.(flavor).startup.kernel` | linux |
| `startup.initramfs` | `flavors.(flavor).startup.initramfs` | cpio |
| `services.service_manager` | `flavors.(flavor).startup.init` | runit |
| `generation` | `flavors.(flavor).base.hierarchy` | linux |
| `generation.manual_pages` | `flavors.(flavor).base.manual_pages` | man_db |
| `generation.userspace_file_systems` | `flavors.(flavor).base.userspace_file_systems` | fuse |
| `services.login_shell` | `flavors.(flavor).base.shells.(shell)` | zsh |
| `services.device_manager` | `flavors.(flavor).hardware.devices` | eudev |
| `hardware.device_firmware` | `flavors.(flavor).hardware.firmware.devices` | linux_firmware |
| `hardware.frequency_scaling` | `flavors.(flavor).hardware.processor.frequency_scaling` | auto_cpufreq |
| `hardware.thermal_management` | `flavors.(flavor).hardware.processor.thermal_management` | thermald |
| `hardware.graphics` | `flavors.(flavor).hardware.graphics.(device)` | mesa |
| `hardware.input_remapping` | `flavors.(flavor).hardware.peripherals.input.remapping` | xremap |
| `hardware.printing` | `flavors.(flavor).hardware.peripherals.printing` | cups |
| `hardware.scanner` | `flavors.(flavor).hardware.peripherals.scanning` | sane |
| `hardware.removable_storage` | `flavors.(flavor).hardware.peripherals.removable_storage` | udisks |
| `hardware.bluetooth` | `flavors.(flavor).hardware.radio.bluetooth` | bluez |
| the adapter `hardware_model/qemu` | `flavors.(flavor).virtualization.hardware` | qemu |
| `audio.sound_server` | `flavors.(flavor).audio.server` | pipewire |
| `audio.speech_synthesizer` | `flavors.(flavor).audio.speech_synthesizer` | speech_dispatcher |
| `services.terminal_login` | `flavors.(flavor).session.login` | agetty |
| `services.session_registry` | `flavors.(flavor).session.registry` | elogind |
| `services.account_service_manager` | `flavors.(flavor).session.account_services` | turnstile |
| `services.program_service` | `flavors.(flavor).services.programs.(program)` | plan |
| `services.message_bus` | `flavors.(flavor).services.message_bus` | dbus |
| `services.task_scheduler` | `flavors.(flavor).services.task_scheduler` | snooze |
| `network.network_manager` | `flavors.(flavor).network.connection` | networkmanager |
| `network.name_resolution` | `flavors.(flavor).network.names.resolution` | openresolv |
| `network.service_discovery` | `flavors.(flavor).network.names.discovery` | avahi |
| `network.firewall` | `flavors.(flavor).network.protection.firewall` | nftables |
| `network.tunnel` | `flavors.(flavor).network.tunnels.(tunnel)` | wg_quick |
| `network.virtual_private_network` | `flavors.(flavor).network.virtual_private_network` | mullvad |
| `network.remote_shell` | `flavors.(flavor).network.remote.shell` | openssh |
| `network.clock_synchronization` | `flavors.(flavor).network.time.synchronization` | chrony |
| `security.authentication` | `flavors.(flavor).security.authentication.stack` | linux_pam |
| `security.authentication_method` | `flavors.(flavor).security.authentication.methods.(method)` | u2f, yubico |
| `security.authorization` | `flavors.(flavor).security.authorization` | polkit |
| `security.privilege_elevation` | `flavors.(flavor).security.privilege_elevation` | sudo |
| `secrets.decryption` | `flavors.(flavor).security.secrets` | sops |
| `security.keyring` | `flavors.(flavor).security.keyring` | gnome_keyring |
| `security.smart_card` | `flavors.(flavor).security.tokens.smart_card` | pcscd |
| `security.hardware_token` | `flavors.(flavor).security.tokens.hardware_token` | yubikey |
| `generation.certificate_authorities` | `flavors.(flavor).security.certificate_authorities` | cacert |
| `display.display_manager` | `flavors.(flavor).display.manager` | sddm, greetd |
| `display.desktop_session` | `flavors.(flavor).display.sessions.(session)` | hyprland |
| `display.desktop_portal` | `flavors.(flavor).display.portals` | xdg_desktop_portal |
| `display.desktop_settings` | `flavors.(flavor).display.settings` | dconf |
| `localization.fonts` | `flavors.(flavor).display.fonts` | fontconfig |
| `package_management.package_manager` | `flavors.(flavor).package_store` | nix |
| `localization.locale` | `flavors.(flavor).identity.locale` | glibc |
| `localization.time_zone` | `flavors.(flavor).identity.time_zone` | tzdata |
| `localization.console_keyboard` | `flavors.(flavor).identity.console` | kbd |

The root `environment` was never approved (owner, 2026-11-30) and left the tree. What a person uses
is a role of the flavor, chosen per user in `preferences.(user)`; the tree of the roles is in
`docs/ARCHITECTURE.md`. The former ports map to the roles as follows.

| Port of the former environment | Role |
|---|---|
| `shell` | `flavors.(flavor).session.shell` |
| `shell_extension` | `session.shell.prompt`, `.navigation`, `.selection`, `.project_variables`, one port each |
| `terminal_multiplexer` | `session.shell.multiplexer` |
| `terminal_emulator` | `applications.terminal` |
| `desktop_session`, `panel`, `notification_center` | `session.desktop`, `.panel`, `.notifications` |
| `lock_screen` | `session.desktop.lock.screen` and `.idle` |
| `screenshots`, `screen_recorder` | `session.desktop.capture.screenshots`, `.recording` |
| `theme`, `cursor`, `fonts`, `toolkit` | `appearance.theme`, `.cursor`, `.fonts`, `.toolkits.(toolkit)` |
| `file_manager`, `remote_storage`, `user_directories` | `applications.files.manager`, `.remote_storage`, `.directories` |
| `text_editor`, `text_viewer`, `text_search_tool` | `applications.text.editors.(editor)`, `.viewer`, `.search` |
| `document_viewer` | `applications.documents.viewer` |
| `web_browser` | `applications.browsers.(browser)` |
| `email_client`, `mail` | `applications.mail.clients.(client)`, `.synchronization`, `.accounts.(account)` |
| `image_viewer`, `video_player`, `music_player`, `music_server` | `applications.images.viewer`, `.media.player`, `.media.music.player`, `.media.music.server` |
| `version_control`, `version_control_client`, `forge_client` | `applications.development.version_control`, `.clients.(client)`, `.forges.(forge)` |
| `coding_assistant` | `applications.development.assistants.(assistant)` |
| `key_agent`, `secrets`, `remote_shell_client` | `applications.keys.agent`, `.secrets`, `.remote.shell` |
| `system_monitor` | `applications.monitoring.resources` |
| `generation` | the home of the user, which the platform builds from the roles |
| `package_manager` | `applications.package_manager` |
| `services.account_program_service` | `session.services` of the home, started by `session.account_services` |

The owner named the port of the variables of a project `project_variables` (ROADMAP, 2026-11-30,
`environment.shell.project_variables`); it lives at `flavors.(flavor).session.shell.project_variables`.

## Phases

Every phase ends with the gate at exit code 0, and its tests come first.

1. **The node form of the module system.** `src/core/module_system`: the port with `key` and
   `presence`, the adapter with settings of its own, the configuration of nodes with `adapter`
   and `adapters`, the placeholders and the errors of the table above. `src/application/assembly`:
   instances, the resolution by entries, the contributions by entries. Every rule has a case in
   the gate `evaluation`.
2. **The walk and the ports in `src`.** The flake walks `src`. Every port moves into its directory,
   one port in each, with its key; `src/core` retains the module system and the general domain. `src/core/composition` yields the structures of `system`,
   `flavors.(flavor)` and `environment` from the tree instead of the extensions.
3. **The adapters beneath their ports.** Every adapter moves beneath its port with its
   `README.md` and its `foreign_code`, and takes the form of an adapter above. The platform
   Linux reads the adapters from the walk, and the directory `adapter` is gone.
4. **The flavors.** The machine assembly builds every flavor, the generation contains each, the
   bootloader writes a boot entry for every flavor of every generation, and a transition compares
   every flavor.
5. **The tree of pools.** The adapters `gpt`, `btrfs`, `ext4`, `lvm`, `cryptsetup`, `linux` of
   the swap and `bind_mount` in the form of the pools, disks by their role and their serial number, and the
   installation reads that tree.
6. **The settings.** Every setting of every adapter is checked against "Nothing is flat": what
   is plumbing becomes a default of the adapter, and the settings of one concept become a
   structure of their own.
7. **The gates.** `boot`, `session` and `transition` state their machines in the new form, and
   the gate `session` is green.
8. **nani.** The configuration of nani in its own repository, with the approval of the owner, in
   the new form; nani in a virtual machine with its secrets, LUKS and btrfs; then on its
   hardware, with the approval of the owner.

## Progress

- `core`, `application`, `adapter`, `platform` and `crates` moved into `src`, as the owner
  demanded; the root contains `src`, `docs`, `nix`, the files of the flake and of Cargo, and the
  old tree.
- Phase 1 complete: `src/core/module_system` has `presence`, the port with `entry`, `collection` and
  `presence`, the adapter with settings of its own, `tree` and `configuration`, and
  `src/application/assembly` resolves by entries; their cases pass. The selection and `membership`
  are gone.
- Phase 2 and 3 for the chain of the start: `src/platform/tree` walks `src`, the ports of
  `system.startup.bootloader`, `system.storage.pools.(pool)` with `gpt`, its partitions and their
  file system `ext4`, `system.storage.shares.(share)` with `nine_p`, `flavors.(flavor)` with
  `startup.kernel`, `startup.initramfs`, `startup.init`, `base.hierarchy`, `hardware.devices`,
  `session.login`, `identity.host_name`, `virtualization.hardware` and
  `security.authentication.stack` live in the tree, with their adapters beneath them. The platform
  builds a generation of every flavor with its manifest and the generation of the machine with
  `flavors.json`, and the gate `boot` boots the console machine in 4.6 of at most 20 seconds.
- The cases of `src/application/machine_assembly` are gone with the old form and are written anew.

## Porting a port and its adapters

The chain of the start is the template: `src/flavors/startup/kernel` and its adapter `linux`,
`src/flavors/base/hierarchy` and `linux`, `src/system/storage/pools` and `gpt`.

1. The port moves out of its file in `src/core/<package>/default.nix` into its own directory at its
   key of the table above, as `default.nix` with a `README.md`. It takes `{core, ports, ...}`, has
   no `name`, states `presence`, its `entry` where a configuration names entries, and names every
   port it depends on as `ports.<path>`. Its structures of reception that other ports share stay
   in `src/core/<package>` as `structures`, and the port and its field of the old `extension` are
   removed from that file.
2. Every adapter moves with `git mv` from `src/adapter/<port>/<tool>` into the directory of its
   port, with its `README.md` and its `foreign_code`. It takes `ports`, names its port and every
   receiver as `ports.<path>`, reads the settings of its port from `node` and only its own
   settings from `settings`, and reads `entries` where it needs the names of its entries.
3. A setting that the configuration of a machine stated at the root of the old form, such as
   `programs` or `configuration_files`, is a setting of the port it belongs to.
4. Nothing of the behavior of a tool changes, no tool is swapped, no setting is left out, and
   foreign code stays as it is.
5. Every rule of `docs/STYLE.md` binds, and nothing is flat.
- The Nix code of the module system, the assembly, the machine assembly, the composition, the walk,
  the platform, the disk image, the run of the gates and the adapters `gpt`, `ext4` and `nine_p` is
  rewritten to the rules of clean Nix code: names for every step, `inherit (builtins)`, `lib` outside
  the core, short lines, and no identifier with a refused word.
- The system subtree is ported: pools, partitions, subpools with volumes, file systems on both,
  unlocking with its factors, swap with its resumption, persistence and accounts. An error an
  implementation yields names its path below its node, and the assembly writes it after the path
  of the instance. Open: the disk image of the platform writes only a root on a
  partition, not yet one on a volume of an encrypted partition.
- Network and security are ported. A specification runs only on a value without type errors, and
  a dependency `type.option (type.collection P)` reads a collection where the configuration states
  it and is nothing where it does not. Open for the final pass: the booleans of the shared
  reception `authentication_service` become enumerations together with every contributor.
- The gates `boot`, `session` and `transition` state their machines in the new form, built from the
  system and the console flavor that `nix/flake/checks/machine_run` shares. Each boots within 20
  seconds from the start of QEMU: the console machine in 4.8, the session of alice with Hyprland,
  elogind and polkit in 4.7, and the switch to a second generation and the rollback in 10.1. The
  session needed two fixes: `/etc/dbus-1/session.conf` included itself, and Hyprland 0.57 reads a
  configuration in Lua only. The gates `evaluation` (224 cases), `line`, `format`, `statix`,
  `deadnix`, `comment`, `word`, `readme` and `core` are green.
- The platform has `extension`, which merges the `src` of a consumer into the tree, and the gate
  `consumer` boots a machine whose own `src` brings the port `flavors.(flavor).banner` and its
  adapter `console`, in 1.8 of at most 20 seconds. `src/adapter` is gone: every adapter lives
  beneath its port.
- The booleans of the shared reception `authentication_service` are enumerations: `session`,
  `root`, `empty_password` and `login_record`, in the structure, in linux_pam and in all eight
  contributors. The gates stay green from the cache, so every generated file is unchanged. The
  full `nix flake check` passed before this pass.
- Brave is built from the archive for Debian of its release 1.100.59, as the part `brave` of the
  adapter `chromium`, since nixpkgs removed it on 2026-11-03. The setting `distribution` of the
  adapter chooses Chromium or Brave. An environment with Brave as its default browser exports
  `BROWSER=brave` and opens every page of HTML with `brave-browser.desktop`; the environment with
  Chromium differs only in the new setting of the manifest.
- The bootloader receives `early_files`, every file of the machine itself that the initramfs
  reads, such as a key file or the location of the swap to resume from, instead of
  `secret_files`, since the location of the swap is no secret. The archive, now the part
  `early_archive` of `grub_libreboot` at `early_files/initramfs.cpio`, stays readable by root
  alone, since an early file may be a secret.
- The module system has no open structure and no `extension` any more, nor the errors
  `structure_closure` and `default_absence` that only an extension yielded: a consumer adds a
  port or an adapter where it needs something new. The port `system.accounts.(account)` declares
  its settings `environment` and `login` itself, and `src/core/account` is gone. The registry of
  the checks inherits `concatMap` and the helpers of file sets, and every Nix line of the new tree
  stays within 80 characters.
- The full `nix flake check` passes, and the four gates in QEMU, rebuilt with `--rebuild`, boot
  within 20 seconds from the start of QEMU and yield the same outputs: `boot` in 4.4, `session`
  in 4.7, `transition` with its switch and its rollback in 9.1, and `consumer` in 1.8.
- `src` contains the layers alone: `src/core`, `src/application` and `src/adapter`, with the tree
  of ports in `src/adapter/{system,flavors,environment}` and the platforms in
  `src/adapter/platform`. The crates live below `crates` in the root again, as the owner decided.
- Three independent reviews found 78 defects. Three waves fixed them: flat settings and
  documents (with their Rust readers), duplicated helpers, adjectives as names and values, a
  secret of OBS in the store, the features of Brave, the disk image that wrote ext4 for every
  root, equal digests of two environments, errors of the tree repeated per environment,
  unchecked settings of adapters, the gate `comment` that missed trailing comments, the probe of
  `/run/wrappers` in the wrapper of Chromium, and the theme of Yazi, which never followed the
  flavor. Five questions went to the owner as Q2 to Q6 of `docs/ROADMAP.md`.
- Every concept has its cases: the gate `evaluation` runs 2201 cases of 301 directories, and the
  registry hands every list of cases the arguments it declares. The full `nix flake check`
  passes, and the four gates in QEMU, rebuilt, boot in 4.8, 4.9, 9.1 and 1.9 of at most 20
  seconds.
- The disk image writes a root of btrfs with `mkfs.btrfs --rootdir`, every subvolume filled with
  the content of its mount point, and the initramfs loads the modules of the checksums of btrfs,
  its soft dependencies, which the closure of the modules does not follow. The gate `btrfs_root`
  boots such a machine with the subvolume `home` in 2.6 of at most 20 seconds. A root on a
  subvolume, on a volume of a subpool or none at all is an error of the image, never a crash.
- The final full `nix flake check` passes, and the five gates in QEMU, rebuilt, boot within 20
  seconds: `boot` in 4.3, `btrfs_root` in 3.6, `session` in 5.1, `transition` in 9.0 and
  `consumer` in 1.9.
- The decisions of the owner of 2026-11-30 are present. The port of direnv is
  `environment.shell.project_variables`. The port `system.hardware.firmware.platform` exists
  with the adapter `libreboot`, whose interface states its payload; `grub_libreboot` depends on it
  and refuses a firmware without the payload `grub`, and the gates state it beside the new
  processor `amd`, since QEMU hands them the processor of the host. The registry of sessions
  writes the actions `lock`, `suspension`, `shutdown` and `restart` at the paths `core.login`
  states, so hypridle and sddm never call `loginctl` themselves, and the gate `session` checks the
  action in the running machine. A service of authentication states its `admission`, the
  password, a refusal or a passage of named or ordinary accounts, which `linux_pam` turns into
  PAM, so no stack in the format of PAM is left outside the adapter, and a factor or a participant
  names the `module` of the stack.
- `grub_bios` is the second adapter of `system.startup.bootloader`, beside the firmware `bios`. Both
  adapters of GRUB share the part `menu` of `grub_libreboot`; `grub_bios` builds its core image with
  `grub-mkimage` and states its `installation`, a program that writes `boot.img` and the core image
  onto a disk as `grub-bios-setup` does, without guessing a device. A partition states its
  `purpose`, `data` or `bios_boot`, and the disk image types every partition and runs the
  installation. The gate `bios_boot` boots such a machine through the BIOS of QEMU, with no
  payload, to its login prompt in 3.1 of at most 20 seconds. The shared run of the gates names its
  `boot_source`, `payload`, `disk` or `kernel`, instead of a boolean.
- The full `nix flake check` passes, and the six gates in QEMU, rebuilt, boot within 20 seconds:
  `bios_boot` in 3.1, `boot` in 4.4, `btrfs_root` in 3.6, `session` in 4.3, `transition` in 9.1
  and `consumer` in 2.2. No question of `docs/ROADMAP.md` is open.

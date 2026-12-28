# Channels

The channels of the interface `linux` and the structure of each. An adapter that states
`kernel_interfaces = [ "linux" ]` offers its realization in these channels, and the adapter that
reads a channel states the dependency `type.realizations "<channel>" <structure>` with the
structure of this map, such as `channels.services`, so every value of the channel is checked and
filled against the one structure of its channel. The platform hands the assembly every structure of
this map, so a channel that a machine offers but no selected adapter reads still fills its values.

| Channel | Structure | Its values |
|---|---|---|
| `root` | `generation.activation_work` | programs, files, links, directories, accounts, groups, mounts and phases of invocations of the root of a flavor |
| `services` | `work.system` of `src/core/services` | the services of the init, the invocations of its start and of its shutdown and its probes |
| `early` | `work.early` of `src/core/startup` | what the initramfs needs before the root is mounted |
| `drivers` | `work.kernel` of `src/core/startup` | the modules, parameters and tunables of the kernel |
| `devices` | `services.device_work` | the rules, the access and the kinds of the devices |
| `bus` | `message bus work` | the `bus_work` of the services and the `session` services of the bus |
| `authorization` | `permission.work` | the providers, the needs and the realizations of the authorization |
| `authentication` | `security.authentication.work` | the services, factors and participants of the authentication |
| `firewall` | `firewall.work` of `src/core/network` | the openings and the bridges of the firewall |
| `persistence` | `persistence work` | the `directories` and the `files` the persistence retains |
| `home` | `home` | the programs, files, links, directories, session, activation, persistence, secrets and probes of an account |
| `probes` | `probes work` | the `probes` an adapter offers about itself: each with its `name`, the `invocation` that succeeds once what the adapter realized works in the running machine, the `expectation` it then reports, whether it marks the `readiness` of the machine, so the check of a machine runs it before every other probe once the machine started, and whether it takes `repetition` until it passes, true by default; the channel orders nothing |
| `emulation` | `emulation work` | the form an adapter takes in a machine that QEMU emulates, which the checks of a machine read, so they name no adapter: the `settings` that replace those of its node there, its `removal` where QEMU cannot be what it drives, the `passphrase_prompts` at which a start asks for the passphrase, the `refusal_reports` with which a start refuses a key, the `firmware_image` an emulated machine reads instead of its firmware, a `refusal`, the `settings` of its node with which a start refuses the key, and a `rescue`, the `inputs` that reach its shell of rescue on a second start and the `reports` that shell must print |
| `boot` | `work.boot` of `src/core/startup` | what the bootloader writes beside every entry |
| `unlocking` | `unlocking work` | the encrypted `locations` the unlocking opens |
| `tasks` | `task scheduler work` | the timed `tasks` |
| `portals` | `portals work` | the `backends` of the portals |
| `shells` | `shells work` | the `terminal_variables` every shell retains |
| `name_service` | `name service cache work` | the `modules` of the cache of the name service |
| `account_services` | `work.account` of `src/core/services` | the services of every account |
| `hypervisor` | `hypervisor work` | the `hooks` of the guests, each with its devices and its start and stop |
| `tokens` | `hardware token work` | the programs of the `arrival` of a token and the `passphrase` prompts |
| `shell` | `shell work` | the `initialization` of the shell of the session, code of a shell |
| `desktop` | `desktop work` | the `control_protocols`, the sockets of the compositor its roles require, and the `terminals` with the class of their windows |
| `audio` | `audio work` | the `socket` of the sound server of an account, its `protocol`, `pulseaudio`, and its `path` below the runtime directory of the account, and the `protocols` its clients speak to it, `pipewire` or `pulseaudio` |
| `bootloader` | `bootloader work` | the `phases`, the `menu`, the `files`, the `installation`, the `formats` it reads, the `pool_compatibilities`, the `early_archive`, the `firmware_selections`, the `efi_signature`, the `card_signature`, true where cards sign the boot files, and the `payload` of the bootloader of the machine |
| `boot_partitions` | `boot partitions work` | the `efi_system` partition and the `bios_boot` location of the bootloader of the machine, each a pool and a partition, the location of BIOS boot without a partition where the code is written into the gap of its table |
| `userland` | `userland work` | the `shell` of the userland with its program, its login shells and its refusal, its `packages`, its `privileged_programs`, its `configuration_files` and its `commands` of the activation |
| `initramfs` | `initramfs work` | the directory of the `modules` the image of the initramfs contains with their aliases, which the generation retains as `initramfs_modules` |
| `kernel` | `kernel work` | the tree of the `modules` of the kernel of a flavor, from which the initramfs takes the modules it contains |
| `logging` | `logging work` | the `directory` below which the logging retains the log of every service in the directory of its name |
| `login` | `login work` | the `device_marker` through which the login hands a device to the active session, and its `runtime_directory_creation`, whether it creates the runtime directories of the accounts |
| `applications` | `linux application` of `applications` | the `command`, the `desktop_entry` and the `window_class` of an application |
| `elevation` | `elevation work` | the `identifier_variable`, the variable of the environment in which an elevation hands a program the identifier of the account that asked for it |
| `sealed_keys` | `sealed keys work` | the `keyring_prefix`, the prefix of the description of every key of the sealing that the unlocking derives from a card and hands to the keyring of the kernel for the secrets, and the `recipients`, the recipients of age of the cards whose keys of the sealing open the sealed copies of the secrets |
| `name_resolution` | `name resolution work` | the `resolvconf_program`, a program that speaks the command line of resolvconf, for a tool that hands its nameservers to resolvconf by itself |
| `notifications` | `notifications work` | the `sender` of a service of notifications of a user, which a center of notifications or a panel that serves them offers and the token reads to decide on the notification of a touch |
| `secrets` | `secrets work` | the `secrets` of the machine, each an `offer` of `src/core/secrets` that the adapter of the secrets that claims its source locations |
| `keyring` | `keyring work` | the `protocol` through which a program reaches the keyring, `secret_service` |
| `locale` | `locale work` | the `session_variables` through which a service speaks the language of the flavor |

A hook of the hypervisor names its `devices` by their bus address, such as `0000:03:00.0`, and
every argument of its `start` and its `stop` is a text. Each other address and each parameter of the
kernel there is a `type_mismatch` at that location.

An application of a port names itself in the channel `applications` by the `command` of the
application of its interface, so a reader that receives the interface of a port, such as the default
terminal, finds its desktop entry and the class of its window by that command.

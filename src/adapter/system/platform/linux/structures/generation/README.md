# Generation

The structures of a generation on Linux, each extending the concept of `src/core/generation`. The
init of a flavor, which composes its root, reads the `activation_work` that the adapters of its
flavor offer in the channel `root`:

- `accounts`, the `account_record` of every account, with its name, its home, its shell, its
  identifier, the file of its password and its groups;
- `programs`, the packages whose programs, libraries and data the machine offers to everyone;
- `program_caches`, each the path of a program in the store that builds a cache of the programs,
  such as the cache of the fonts or of the icons: the environment of the programs runs it with
  its own path as the argument, once every program is in it, so the cache is part of the
  environment;
- `package_outputs`, the outputs of every program the machine offers beside its usual ones, such
  as `man` for the manual pages;
- `configuration_files`, each a `configuration_file`: a path, its source and its mode, `0644`
  unless it states another, which the machine receives as a real file that root can edit;
- `links`, each a path and its target;
- `directories`, each a `managed_directory`: a path and its mode, `0755` unless it states another,
  directories of state the machine retains;
- `groups`, the groups the machine has even without a member;
- `session_variables`, each a name and its value, the variables of every session;
- `host_names`: `host_names.sources`, the sources the name service switch queries for the address
  of a host, before the files of the machine and the DNS, and `host_names.tables`, the files of
  host names and their addresses in the format of `/etc/hosts`, which `/etc/hosts` joins, such as
  the names of the machine itself and the block lists of a flavor;
- `privileged_programs`, each a `privileged_program`: a path, its source, its mode, `4755` unless
  it states another, and, if it names them, its capabilities in the text `cap_from_text` reads,
  such as `cap_setuid+ep`;
- `service_accounts`, each a `service_account`, the account a service runs as, with its home,
  `/var/empty` unless it states another, and the groups it is a member of; every group a
  membership names is a group of the machine;
- `memberships`, each a `membership`, a `group` and an `account`, an account or a service account,
  that is a member of that group beside the groups its record names, such as the translation of a
  grant;
- `phases`, the `activation_phases` of the core, each a list of invocations;
- `mounts`, each an `activation_mount`: a `mount_point` and the `invocations` that mount a file
  system there once the activation has written the entries, which the activation runs before the
  phase `start`, every mount after the mount of every mount point above it, so `/boot/efi` is
  mounted after `/boot` and never hidden by it;
- `required_paths`, the paths beyond those of the system that the start reads, such as the swap file.

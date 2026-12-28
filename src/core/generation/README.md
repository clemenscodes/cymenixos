# Generation

The structures of a generation that several ports share, each the concept alone; how a platform
realizes it, such as the mode of a file or the groups of an account, is a structure of that
platform that extends the one of the core.

- `account_record` is an account of an account by its `name`.
- `service_account` is the identity a service runs as, by its `name`.
- `configuration_file` is a file the operator of the machine edits: its `path` and the `source` of
  its content.
- `managed_link` is a link the generation manages: its `path` and its `target`.
- `managed_directory` is a directory of state the generation retains, by its `path`.
- `session_variable` is a variable of every session: its `name`, its `value` and its `separator`,
  such as `:`, where the variable is a list that several providers join, none by default.
- `privileged_program` is a program with rights beyond those of its caller: its `path` and the
  `source` of the program.
- `activation_phases` are the phases of an activation, each a list of invocations that its
  program runs in the order of the list: `preparation`, which run on every activation before it
  writes the entries and realizes the accounts while the machine starts, and after it on a switch,
  such as the decryption of the secret that contains the hash of a password; `start`, which run
  once while the machine starts; `transition`, which run on every activation, the start and every
  switch; `home_activation`, which follow the transition, so every account is realized and its
  secrets are its own, such as the activation of a home; `completion`, which follow every other
  phase of an activation, so the services of a
  generation start only once its activation is done; `provisioning`, which the program `boot` runs
  before the phase `boot`, such as the decryption of a host key with the card of the owner; `boot`,
  which `cymenixos boot` runs once it has installed the boot files of a generation and before it
  writes the menu, so the first start of the generation finds what its menu loads, such as the
  archive of the early files, even where another system ran the boot; `signature`, which the
  program `signature` runs once the boot files are signed; `rescue`, which the rescue shell of
  the activation runs before its shell, such as the network and the SSH server through which the
  owner reaches a machine whose activation failed; `access`, which the program `activation` runs
  right after it mounted the memory of the machine, only while the machine starts, such as the
  SSH server through which the owner reaches the machine while it activates; and `release`, which
  the program `start` runs last, right before it hands over to the init, such as the end of that
  server, so the services of the init find its port free.
- `generation_entry`, a name and a path, is an entry of the generation of a flavor.

`directory_file` yields the configuration file of a name in a directory from its source.

`manifest_record` turns an entry of the manifest of an assembly into its record in
`manifest.json`, the file the transition program reads: `instance_path`, the dotted path of its
instance, such as `flavors.console.startup.kernel`, `adapter_name`, the name of its adapter, its
`digest`, its `adapter_cost` and its `setting_costs`.

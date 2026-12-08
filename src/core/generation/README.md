# Generation

The structures of a generation that several ports share, each the concept alone; how a platform
realizes it, such as the mode of a file or the groups of an account, is a structure of that
platform that extends the one of the core.

- `account_record` is an account of a person by its `name`.
- `service_account` is the identity a service runs as, by its `name`.
- `configuration_file` is a file the operator of the machine edits: its `path` and the `source` of
  its content.
- `managed_link` is a link the generation manages: its `path` and its `target`.
- `managed_directory` is a directory of state the generation keeps, by its `path`.
- `session_variable` is a variable of every session: its `name`, its `value` and its `separator`,
  such as `:`, where the variable is a list that several contributors join, none by default.
- `privileged_program` is a program with rights beyond those of its caller: its `path` and the
  `source` of the program.
- `activation_steps` are the steps of an activation: `preparation`, which run on every activation
  before it places the entries and realizes the accounts while the machine starts, and after it on
  a switch, such as the decryption of the secret that contains the hash of a password; `start`,
  which run once while the machine starts; `transition`, which run on every activation, the start
  and every switch; `completion`, which follow every other step of an activation, so the
  services of a generation start only once its activation is done; `provisioning`, which the
  plan `boot` follows before every step of `boot`, such as the decryption of a host key with the
  card of the owner; and `boot`, which
  `cymenixos boot` follows once it has installed the boot files of a generation and before it
  writes the menu, so the first start of the generation finds what its menu loads, such as the
  archive of the early files, even where another system ran the boot.
- `generation_entry`, a name and a path, is an entry of the generation of a flavor.

`directory_file` yields the configuration file of a name in a directory from its source.

`manifest_record` turns an entry of the manifest of an assembly into its record in
`manifest.json`, the file the transition program reads: `instance_path`, the dotted path of its
instance, such as `flavors.console.startup.kernel`, `adapter_name`, the name of its adapter, its
`digest`, its `adapter_cost` and its `setting_costs`.

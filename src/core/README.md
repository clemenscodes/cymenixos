# Core

The domain. `module_system` knows no machine: the port, the adapter, the types, the tree of ports,
the check of a configuration against it and the manifest. Beside it, the general domain applies
to every machine: `authority`, `error`, `authentication`, `permission` and `composition`, the
check of the authority of a tree of ports.

The packages of concepts are `process`, `startup`, `services`, `storage`, `generation`, `login`,
`security`, `network`, `secrets`, `applications`, `appearance`, `desktop`, `region`, `input`
and `concern`, the binding of a concern with the exception of a role. Each contains the structures and the decisions that several
ports of its scope share; the ports themselves and their adapters live in the tree below
`src/adapter/system`, `src/adapter/flavors` and `src/adapter/preferences`. `default.nix` gathers
them into the value `core`. The code below `core` reaches `builtins` alone.

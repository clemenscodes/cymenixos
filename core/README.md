# Core

The domain. `module_system` knows no machine; beside it, the general domain applies to every
machine: `authority`, `error`, `authentication`, `permission`, `account` and `composition`,
which composes `machine` and `environment` from the packages of concepts. The packages of
concepts are `process`, `startup`, `services`, `storage`, `identity`, `hardware`, `generation`
and `login`, each with its ports, its structures and its extension of the machine or of its
accounts.
`default.nix` gathers them into the value `core`. The code below `core` reaches `builtins` alone.

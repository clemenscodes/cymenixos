# Core

The domain. `module_system` knows no machine; beside it, the general domain applies to every
machine: `authority`, `error`, `authentication`, `permission`, `account` and `composition`,
which composes `machine` and `environment` from the packages of concepts. `default.nix` gathers
them into the value `core`. The code below `core` reaches `builtins` alone.

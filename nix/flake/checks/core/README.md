# Core

Refuses every Nix file below `src/core` or `src/application` that names `pkgs`, `packages`,
`nixpkgs` or `lib`, because the core and the application reach `builtins` alone.

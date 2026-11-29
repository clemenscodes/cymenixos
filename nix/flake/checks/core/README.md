# Core

Refuses every Nix file below `core` that names `pkgs`, `packages`, `nixpkgs` or `lib`, because
the core reaches the module system and `builtins` alone.

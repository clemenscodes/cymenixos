# Evaluation

Runs every case of the directories that `nix/flake/checks/default.nix` names: the module system,
the application, the core, the platform Linux and the ports and adapters with cases of their own.
Every directory is a check of its own, `directory`, which fails with the name, the outcome and the
expectation of every case of it that differs, so a change rebuilds only the checks of the
directories whose cases it changes. The gate depends on every one of them and passes once all pass.

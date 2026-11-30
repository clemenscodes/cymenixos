# Evaluation

Runs every case of the directories that `nix/flake/checks/default.nix` names: the module system,
the application, the core, the platform Linux and the ports and adapters with cases of their own.
It fails with the name, the outcome and the expectation of every case that differs.

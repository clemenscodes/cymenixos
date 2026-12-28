# Deployment wait

Runs `cymenixos deploy` against a simulated host and refuses a wait of the deployment that behaves
otherwise than its cases state: how often it asks, how long it pauses, when it gives up, what it
reports meanwhile and which error ends it.

`simulated_program.py` answers as `ssh`, `ssh-keyscan`, `ssh-keygen`, `nix-store`, `fido2-token` and
`pinentry` from the list of answers of its case. `simulated_system.c` is loaded into the program
and replaces its clock: a pause ends at once and moves the simulated time forward, so a deadline of
15 minutes passes in seconds and no case depends on the load of the machine. It also gives the
program a table of routes and records the magic packets it sends. `deployment_wait.py` contains the
cases. The last one covers the search of a disk that never appears.

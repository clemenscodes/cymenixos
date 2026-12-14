# sudo

The adapter `sudo` of the port `PrivilegeElevation` of the family `transition`: it hands a machine
generation that an account built without privilege to `sudo cymenixos switch <generation>` or `sudo
cymenixos boot <generation>`, so only the transition runs as root, on the terminal of the account,
where sudo requests the password. Success is the status `Success`, and every other exit status is a
`Refusal` with that status, such as 3 for a change that needs a reboot, which `cymenixos` as root
already reported. A transition that a signal ended is an error.

The program it hands to sudo is the `cymenixos` of the generation itself, its entry
`cymenixos/bin/cymenixos`, where the generation names one, and the `cymenixos` of the `PATH`
otherwise, so the transition always reads the records of a generation with the program that wrote
them and a field a newer generation adds never fails in the program of the running one.

It reads the privilege of whoever runs `cymenixos` from the owner of `/proc/self`, the effective
user of the process: the identifier 0 is root, every other one an account, so the use case refuses
to build a generation as root.

It runs the program of the elevation that `ELEVATION_PROGRAM` names, which the adapter of the port
`flavors.(flavor).security.privilege_elevation` hands the command of the machine, such as
`/usr/bin/sudo`. Where the machine chooses no such adapter, the variable is absent, and a request
that needs root fails with an error that says so, so an account runs it as root.

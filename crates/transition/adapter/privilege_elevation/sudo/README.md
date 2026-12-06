# sudo

The adapter `sudo` of the port `PrivilegeElevation` of the family `transition`: it hands a machine
generation that a person built without privilege to `sudo cymenixos switch <generation>` or `sudo
cymenixos boot <generation>`, so only the transition runs as root, on the terminal of the person,
where sudo requests the password. Success is the status `Success`, and every other exit status is a
`Refusal` with that status, such as 3 for a change that needs a reboot, which `cymenixos` as root
already reported. A transition that a signal ended is an error.

It reads the privilege of whoever runs `cymenixos` from the owner of `/proc/self`, the effective
user of the process: the identifier 0 is root, every other one a person, so the use case refuses
to build a generation as root.

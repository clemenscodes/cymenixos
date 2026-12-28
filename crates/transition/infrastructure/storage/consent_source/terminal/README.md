# transition_infrastructure_storage_consent_source_terminal

The adapter of the port `consent_source` that requests the consent of an account at the terminal.
Before a disk is overwritten it prints `cymenixos: type the serial <serial> to overwrite it: ` on
the standard error, so a report on the standard output stays clean, and
reads a line, and exactly the serial is the consent to overwrite. Before a migration it prints
`cymenixos: type yes to migrate: `, and exactly `yes` is the consent. Where the standard input is
no terminal, both requests are refused without reading anything, so a script never overwrites a
disk by accident.

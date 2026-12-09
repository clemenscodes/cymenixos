# Transition

A step of the check `software`: the generation of a machine of the platform Linux with its flavor `console`. Its first program
service checks the file hierarchy, runs a program built elsewhere through
`/lib64/ld-linux-x86-64.so.2`, edits `/etc/hostname`, and switches the machine with
`cymenixos switch` to a second generation. The program service of the second generation checks
that the switch replaced the edited file and removed the link of a service of the first
generation, leaves a marker and rolls the machine back with `cymenixos roll-back`, and the first
generation reports the rollback. The step fails unless the serial console states every report
within 20 seconds from the start of QEMU. The checks are the scripts beside this file, and
`foreign_program` is the program built elsewhere.

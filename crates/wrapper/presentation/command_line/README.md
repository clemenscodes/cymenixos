# wrapper_presentation_command_line

The program `cymenixos-wrapper`, the capability wrapper. A generation installs a copy of it, with
the line `cymenixos-wrapper-target <program>` appended, as a privileged file at the path of the
program, with the capabilities the program needs and the mode `0755`, since the wrapper reads its
own last line. Run, it hands its capabilities and its arguments to the program, restores the
session variables of `/etc/environment` that the loader dropped, and replaces itself with the
program; it parses no argument of its own. Every error reaches the standard error with its reason.

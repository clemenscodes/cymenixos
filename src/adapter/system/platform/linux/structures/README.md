# Structures

The structures of the platform Linux. Each extends a concept of the core with what Linux makes of
it, such as the mode of a file, the groups of an account or the bus of the system, so the core
knows no operating system. The platform hands them to every declaration of the tree as
`platform.structures`, by the concept of the core they extend: `generation`, `secrets`,
`services`, `applications`, `permission`, `security` and `storage`. Beside them, `shell` states the languages
of the shells of Linux and the initialization of a shell, `desktop` the control protocols of the
compositors of Linux, `kernel` the modules of a kernel of Linux, `boot` where a bootloader of Linux retains its boot files,
and `channels` states the channels of
the interface `linux` with the structure of each, which the adapters that state
`kernel_interfaces = [ "linux" ]` offer and read.

# wrapper_application

The use case of a capability wrapper. `handoff` reads the program the wrapper starts, reads
the session variables, restores the ones the loader dropped, raises every permitted capability of
the process into its inheritable and ambient sets, so the program and everything it starts retain
them although none of them is privileged, and replaces the process with the program, with the
arguments of the call. Nothing is raised and nothing started when the program or the session
variables cannot be read. Its driven ports are `target_source`, `session_source`, `loader`,
`capability_controller` and `process_replacement`, which a `composition` names, and they speak the
types of the application. A call is what the wrapper received: its arguments, the name of the
program first, and the names of the variables of its environment. A capability set is the bits of
the capabilities of a process. An invocation is the program, the arguments and the restored
variables the wrapper replaces itself with.

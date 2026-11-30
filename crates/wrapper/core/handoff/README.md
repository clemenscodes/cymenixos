# wrapper_core_handoff

The domain of the handoff of a capability wrapper to its program. A call is what the wrapper
received: its arguments, the name of the program first, and the names of the variables of its
environment. A session variable is a name and a value that the session of every account states. A
capability set is the bits of the capabilities of a process. A restoration decides which session
variables the wrapper sets again: every session variable whose name the loader drops from a
privileged program and the call no longer has, with the value of the session, so a caller never
chooses the value. An invocation is the program, the arguments and the restored variables the
wrapper replaces itself with.

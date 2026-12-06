# The cases of openssh

Every case assembles the machine of `applications/text/tests/fixture` with the adapter `openssh`
as the remote shell and reads the instance of a user at `remote.shell`: its programs, its
configuration and the private directories of its keys, the directory the machine keeps, the agent
among the services of the login with its socket in every session, the effect of a host, of an
exclusive identity and of a fallback on the configuration, and a host alice adds that reaches her
configuration alone.

No case builds a package or reads a built file. The cases about the configuration compare the
path of `.ssh/config` with the path of a `writeText` of the text they expect, and two files are
the same file exactly when the paths agree.

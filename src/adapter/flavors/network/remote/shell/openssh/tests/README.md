# The cases of openssh

Every case fills or checks a value against the settings of the adapter, its login, its authorized
keys, its forwarding, its known hosts and its modulus, or calls its implementation with a node
that states two ports and the keys of an account, and compares the channels of its realization,
the service, the openings, the files and the invocation of its realizations with their expectation.

No case reads a file that a build produced, so the cases evaluate without building anything. The
cases of the configuration replace `writeText` by a function that returns the text itself, and
compare the lines of `sshd_config` for the passwords, the login of root, the keyboard interaction,
the files of authorized keys and the forwarding, by default and as a declaration states them.

# The cases of isync

Every case assembles the machine of the cases of the roles with the accounts of mail of alice and
the adapter `isync` as their synchronization, and reads what alice receives: the files, programs,
directories and variables of the session, the directory that persists, a private directory and a
watch of the inbox for every account, the effect of the mailbox directory, of the interval and of
the default account, the interface that hands the mailbox directory and the program of submission
to the clients of mail, and the error of a synchronization without accounts.

No case builds a package or reads a built file. The cases about the text of the files and of the
program that synchronizes call the implementation of isync directly, with the filled accounts and
settings, and with a `writeText` and a `writeShellApplication` that hand back their text instead
of a file. One case shows that the machine places exactly that text: the path of its `isyncrc` is
the path of a `writeText` of the text of the implementation.

# The cases of svlogd

Every case calls the implementation of the adapter with the settings of its port and its own, and
compares its settings, its receivers, the script of its recorder and the directory of the logs with
its expectation: the stamp of every line, the file `config` that a declared rotation writes and
that no rotation removes. The cases load the adapter with a `writeShellApplication` whose path
begins with the text of its script, so they read the script without building it.

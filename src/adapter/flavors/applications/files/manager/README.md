# Manager

The port `flavors.(flavor).applications.files.manager`, an `Option`: the programs an account browses
and opens files with, a list of adapters side by side: its node selects them by their names in
`adapter`, such as `adapter = [ "yazi" ];`, and retains the settings of each under `adapters.<name>`.
Its setting `default_manager` names one of the adapters it selects, or none: the manager that
another role opens a directory in, such as the remote storage; where the node selects one adapter
alone, that one is the default. The interface of every manager is a tool of `core.applications`:
the `command` that starts it, the `media_types` it opens and whether it is the default, and an
adapter for Linux offers its desktop entry in the channel `applications`, beside its command. It
reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`, where the flavor
has one. Its setting `appearance` is the exception of the appearance,
`core.appearance.structures.exception`, where the managers differ from every other program of the
account, such as a theme of their own.

It reads the directories of its user, `flavors.(flavor).applications.files.directories`, where the
flavor has them. Its setting `shortcuts` names, for every short command of the shell, the
directory of the account that command opens in the manager, by its name in the `paths` of the
directories, such as `D = "downloads";`, none by default. An account without directories has no
shortcut, and a shortcut that names a directory the account does not have is an error at its key.

Every other setting retains the behaviour of the managers until the account states it:

- `listing`: whether the list shows `hidden_files`, `false` by default, and the
  `link_targets` of links, `true` by default; each is a boolean.
- `deletion`: what removing a file does, `trash`, which moves it to the trash, by default, or
  `erasure`, which removes it at once.
- `shell`: its `binding`, the key of the line editor of the shell that opens the manager in the
  working directory, such as `^o`, none by default.

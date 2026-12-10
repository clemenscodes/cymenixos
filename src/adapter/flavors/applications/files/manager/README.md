# Manager

The port `flavors.(flavor).applications.files.manager`, an `Option`: the programs a person browses
and opens files with, a list of adapters side by side: its node selects them by their names in
`adapter`, such as `adapter = [ "yazi" ];`, and keeps the settings of each under `adapters.<name>`.
Its setting `default_manager` names one of the adapters it selects, or none: the manager that
another role opens a directory in, such as the remote storage; where the node selects one adapter
alone, that one is the default. The interface of every manager is a tool: the `command` that starts
it, its `desktop_entry`, if it has one, the `media_types` it opens and whether it is the default. It
reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`, where the flavor
has one. Its setting `appearance` is the exception of the appearance,
`core.appearance.structures.exception`, where the managers differ from every other program of the
person, such as a theme of their own.

It reads the directories of its user, `flavors.(flavor).applications.files.directories`, where the
flavor has them. Its setting `shortcuts` names, for every short command of the shell, the
directory of the person that command opens in the manager, by its name in the `paths` of the
directories: `D` the downloads, `I` the pictures, `M` the music, `S` the screenshots, `V` the
videos, `docs` the documents, `isos` the disk images, `ne` the configuration of the machine,
`machine_configuration`, which the package manager of the person contributes to the directories,
`notes` the notes and `rr` the sources, by default. A person without directories has no shortcut.
A default shortcut whose directory the person does not have is left out, such as `ne` for a person
whose package manager names no configuration of the machine in the home, while a shortcut the
person states that names a directory the person does not have is an error at its key.

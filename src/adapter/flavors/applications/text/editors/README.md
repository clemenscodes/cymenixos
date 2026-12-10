# Editors

The port `flavors.(flavor).applications.text.editors`, a role of an account and an `Option`: the
editors of text a person runs, such as `zed`, `vscode` and `neovim` side by side, each for its own
use, a list of adapters: its node selects them by their names in `adapter`, such as `adapter = [
"neovim" "zed" ];`, and keeps the settings of each under `adapters.<name>`. Its setting
`default_editor` names one of the adapters it selects, or none: the one editor every program starts
to edit a text, and the program that opens the types of files it names; where the node selects one
editor alone, that one is the default. The default editor states its command in `EDITOR` in every
session of its user, through `default_variables` of `platform.applications`; every other editor
states none.

Every editor reads the theme and the monospace and text fonts of the appearance of its user, each
where the flavor has one. The setting `appearance` of the node is the exception of the appearance of
`core.appearance`: every field it states wins over the concern of `flavors.(flavor).appearance` for
the editors alone, such as `appearance.fonts.monospace.size = 17`.

The interface of every editor states four things:

- `application`, the `application` of `core.applications`: the `command` that starts it, its
  `desktop_entry`, if it has one, and the `media_types` it opens as the default editor;
- `surface`, where it shows a text: `terminal`, inside a terminal, or `window`, in a window of its
  own;
- `comparison`, how the editor compares files. Its `difference` shows two files side by side and
  its `merge` merges three into a result, each none where the editor offers none. Each is an
  `invocation` of `core.process` and its `files`, the order in which the files follow its
  arguments: `original` and `revision` for a difference, and `current_version`, `incoming_version`,
  `base` and `result` for a merge.
- `default`, whether it is the default editor of the node, false unless it states it.

A port that needs the default editor of a person depends on `type.map (type.adapter
ports.flavors.applications.text.editors)`, a map from the name of every editor to its interface, and
takes the default through `module_system.selection`.

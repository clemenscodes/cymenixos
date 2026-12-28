# Editors

The port `flavors.(flavor).applications.text.editors`, a role of an account and an `Option`: the
editors of text an account runs, such as `zed`, `vscode` and `neovim` side by side, each for its own
use, a list of adapters: its node selects them by their names in `adapter`, such as `adapter = [
"neovim" "zed" ];`, and retains the settings of each under `adapters.<name>`. Its setting
`default_editor` names one of the adapters it selects, or none: the one editor every program starts
to edit a text, and the program that opens the types of files it names; where the node selects one
editor alone, that one is the default. The default editor states its command in `EDITOR` in every
session of its user, through `default_variables` of `platform.applications`; every other editor
states none.

Every editor reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
where the flavor has one, and the port reads nothing else. An editor reads what else its program
takes itself: `vscode` and `zed` the fonts of the appearance, and `zed` alone the region of its
user, `flavors.(flavor).region`, the keyboard, `flavors.(flavor).input.keyboard`, and the
selection, `flavors.(flavor).session.shell.selection`, with the exceptions of the input and of the
region in its own settings `input` and `region`. The setting `appearance` of the node is the
exception of the appearance of `core.appearance`: every field it states wins over the concern of
`flavors.(flavor).appearance` for the editors alone, such as
`appearance.fonts.monospace.size = 17`.

The interface of every editor states six things:

- `application`, the `application` of `core.applications`: the `command` that starts it and the
  `media_types` it opens as the default editor, while an adapter for Linux offers its desktop entry
  in the channel `applications`, beside its command;
- `aliases`, the aliases of the shell of the account that start it, none by default;
- `surface`, where it shows a text: `terminal`, inside a terminal, or `window`, in a window of its
  own;
- `comparison`, how the editor compares files. Its `difference` shows two files side by side and
  its `merge` merges three into a result, each none where the editor offers none. Each is an
  `invocation` of `core.process` and its `files`, the order in which the files follow its
  arguments: `original` and `revision` for a difference, and `current_version`, `incoming_version`,
  `base` and `result` for a merge;
- `position`, how the editor opens a file at a line, such as the inverse search of a viewer of
  documents that jumps from a page to its source, none where the editor offers none. It is an
  `invocation` of `core.process` whose arguments name the file with `@file@` and the line with
  `@line@`, such as `nvim +@line@ @file@`, and the caller replaces both;
- `default_selection`, whether it is the default editor of the node, false unless it states it.

A port that needs the default editor of an account depends on `type.map (type.adapter
ports.flavors.applications.text.editors)`, a map from the name of every editor to its interface, and
takes the default through `module_system.selection`.

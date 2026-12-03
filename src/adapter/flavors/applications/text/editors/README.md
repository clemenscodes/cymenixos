# Editors

The port `flavors.(flavor).applications.text.editors.(editor)`, a role of an account and an
`Option`: every editor of text a person runs, each an entry with its adapter, such as `zed`,
`vscode` and `neovim` side by side, each for its own use. The collection names the
`default_editor`, one of the entries or none: the place of the one editor every program starts to
edit a text, and the program that opens the types of files it names. The editor this place names
states its command in `EDITOR` in every session of its user, through `default_variables` of
`platform.applications`, which every adapter of an editor calls with its entry; every other entry
states none.

Every editor reads the theme and the monospace and text fonts of the appearance of its user, each
where the flavor has one. The setting `appearance` of an editor is the exception of the appearance
of `core.appearance`:
every field it states wins over the concern of `flavors.(flavor).appearance` for that editor
alone, such as `appearance.fonts.monospace.size = 17` for VS Code.

The interface of every editor states three things:

- `application`, the `application` of `core.applications`: the `command` that starts it, its
  `desktop_entry`, if it has one, and the `media_types` it opens as the default editor;
- `surface`, where it shows a text: `terminal`, inside a terminal, or `window`, in a window of its
  own;
- `comparison`, how the editor compares files. Its `difference` shows two files side by side and
  its `merge` merges three into a result, each none where the editor offers none. Each is an
  `invocation` of `core.process` and its `files`, the order in which the files follow its
  arguments: `original` and `revision` for a difference, and `current_version`, `incoming_version`,
  `base` and `result` for a merge.

A port that needs the default editor of a person depends on
`type.option (type.collection ports.flavors.applications.text.editors)`: its
`settings.default_editor` names the entry of the default editor, or none, and its `interfaces`
name the interface of every editor by the name of its entry.

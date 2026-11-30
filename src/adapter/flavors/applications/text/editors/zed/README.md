# Zed

The adapter `zed` of the port `flavors.(flavor).applications.text.editors.(editor)`: the editor
Zed, from the package of its settings, `zed-editor` of nixpkgs by default, a program of the person
beside television, started as `zeditor` from `dev.zed.Zed.desktop`. Its program finds the programs
of the packages of its setting `path_programs` on its `PATH`, by default the language servers of
Nix `nil` and `nixd` and television. As the default editor of the collection, its command
`zeditor` is the one the associations of the person name in `EDITOR`. It shows a text in a window of its own and
compares two files with `zeditor --wait --diff`, the original and the revision following it, and
offers no merge. `.local/share/zed` and `.config/zed` persist on a machine whose home is erased at
every start.

`.config/zed/settings.json` is `foreign_code/settings.json`, the settings of the person: no
telemetry and no update, the keys of vim on the keymap of VS Code, formats on save, the icons of VS
Code, direnv loaded through the hook of the shell, the panels, the tabs and the language servers as
the person set them. The adapter adds the extensions of its setting `extensions`, which Zed
installs on its own, by default those of the former configuration. Where the person has the theme
of `flavors.(flavor).appearance`, bound with the exception the node of the editor states in
`appearance.theme`, Zed shows One Dark or One Light as the mode of the theme, with the colors of
its palette laid over it in `experimental.theme_overrides`: the background, the text, the accent,
the border, the selection, the panels and the bars, and the states; without a theme Zed keeps its
own. Where the person has the fonts of
`flavors.(flavor).appearance.fonts`, bound with the exception the node of the editor states in
`appearance.fonts`, the font of `monospace` is the font of the buffer and the terminal and the
font of `text` the font of the interface, each with its family and its size; without them Zed
keeps its own fonts.

`keymap.json` and `debug.json` are the files of `foreign_code`. `tasks.json` is
`foreign_code/tasks.json` with Zed and television in place of their placeholders: it finds a file,
a text or the selected text through television and opens it in Zed. Where the person has a default
client of version control, `flavors.(flavor).applications.development.version_control.clients`,
the task `lazygit` of `foreign_code/version_control_task.json` runs its command, which the key
`space g g` starts.

Zed starts the assistants of the person,
`flavors.(flavor).applications.development.assistants`, as its agents: every assistant whose
interface states an `agent_server` is a custom agent server in `agent_servers` under the name of
its entry, with the program, the arguments and the environment of that invocation, and an
assistant without one, or a person without assistants, adds none.

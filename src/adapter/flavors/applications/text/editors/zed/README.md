# Zed

The adapter `zed` of the port `flavors.(flavor).applications.text.editors`: the editor Zed, from the
package of its settings, `zed-editor` of nixpkgs by default, a program of the person, started as
`zeditor` from `dev.zed.Zed.desktop`. Its program finds the programs of the
packages of its setting `path_programs` on its `PATH`, by default the language servers of Nix `nil`
and `nixd`. As the default editor of its node, it states its command `zeditor` in
`EDITOR` in every session of its user. It shows a text in a window of its own and compares two files
with `zeditor --wait --diff`, the original and the revision following it, and offers no merge. It
opens a file at a line with `zeditor @file@:@line@`, its `position`.
`.local/share/zed` and `.config/zed` persist on a machine whose home is erased at every start.

`.config/zed/settings.json` is `foreign_code/settings.json`, the settings of the person: no
telemetry and no update, the keymap of VS Code, direnv
loaded through the hook of the shell, the panels, the tabs and the language servers as the person
set them. The adapter adds the behaviour its settings declare, each left to Zed by default:

- `editing.formatting.trigger`, `save` where every save formats the text, or `manual`;
- `editing.saving.trigger`, `manual`, `delay`, `focus_change` or `window_change`, the moment Zed
  saves by itself, and `editing.saving.delay`, the duration of a save on `delay`, which `delay`
  requires;
- `layout.minimap` and `layout.scroll_bars`, each `shown` or `hidden`;
- `terminal.scrollback.lines`, the lines the terminal keeps, and `terminal.selection.copying`,
  `automatic` where a selection in the terminal is copied at once, or `manual`;
- `trust.worktrees`, `all` where Zed trusts every worktree it opens, or `prompt`.

It also adds the extensions of its setting `extensions`, which Zed
installs on its own, by default those of the former configuration. Where the person has the theme
of `flavors.(flavor).appearance`, bound with the exception the node of the editor states in
`appearance.theme`, Zed shows One Dark or One Light as the mode of the theme, with the colors of
its palette laid over it in `experimental.theme_overrides`: the background, the text, the accent,
the border, the selection, the panels and the bars, and the states, and the icons of VS Code in
the variant of that mode; without a theme Zed keeps its own colors and icons. Where the person has
a region, `flavors.(flavor).region`, bound with the exception the node of the editors states in
`region`, its `clock.hour_cycle` is the `hour_format` of Zed, `hour12` for `twelve_hour_cycle` and
`hour24` for `twenty_four_hour_cycle`; without one Zed keeps its own clock. The style of the key
bindings of the keyboard of the flavor, bound with the exception the node of the editors states in
`input.keyboard`, is `vim_mode` of Zed, `true` for `vim_style` and `false` for `standard_style`;
without a style Zed keeps its own keys.
Where the person has
the fonts of
`flavors.(flavor).appearance.fonts`, bound with the exception the node of the editor states in
`appearance.fonts`, the font of `monospace` is the font of the buffer and the terminal and the
font of `text` the font of the interface, each with its family and its size; without them Zed
keeps its own fonts.

`keymap.json` and `debug.json` are the files of `foreign_code`. `tasks.json` is
`foreign_code/tasks.json` with Zed and the pickers of the default selection of the person,
`flavors.(flavor).session.shell.selection`, in place of their placeholders, where the person has
one: it finds a file, a text or the selected text through the picker of `files` or of `lines` and
opens it in Zed. Without a selection these tasks are left out. Where the person has a default
client of version control, `flavors.(flavor).applications.development.version_control.clients`,
the task `version control` of `foreign_code/version_control_task.json` runs its command, whichever
client it is, and the key `space g g` starts that task by its label.

Zed starts the assistants of the person, `flavors.(flavor).applications.development.assistants`, as
its agents: every assistant whose interface states an `agent_server` is a custom agent server in
`agent_servers` under the name of its adapter, with the program, the arguments and the environment
of that invocation, and an assistant without one, or a person without assistants, adds none.

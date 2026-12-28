# Zed

The adapter `zed` of the port `flavors.(flavor).applications.text.editors`: the editor Zed, from the
package of its settings, `zed-editor` of nixpkgs by default, a program of the account, started as
`zeditor` from `dev.zed.Zed.desktop`. Its program finds the programs of the
packages of its setting `path_programs` on its `PATH`, by default the language servers of Nix `nil`
and `nixd`. As the default editor of its node, it states its command `zeditor` in
`EDITOR` in every session of its user. It shows a text in a window of its own and compares two files
with `zeditor --wait --diff`, the original and the revision following it, and offers no merge. It
opens a file at a line with `zeditor @file@:@line@`, its `position`.
`.local/share/zed` and `.config/zed` persist on a machine whose home is erased at every start.

`.config/zed/settings.json` is `foreign_code/settings.json`, the settings of the account: no
telemetry and no update, the keymap of VS Code, direnv
loaded through the hook of the shell, the panels, the tabs and the language servers as the account
set them. The adapter adds the behaviour its settings declare, each left to Zed by default:

- `editing.formatting.saving`, `true` where every save formats the text, or `false`;
- `editing.saving.trigger`, `delay`, `focus_change` or `window_change`, the moment Zed saves by
  itself, or `null`, the default, where it never saves by itself and the settings state `off`, and `editing.saving.delay`, the duration of a save on `delay`, which `delay`
  requires;
- `layout.minimap` and `layout.scroll_bars`, each `true` where Zed shows it, or `false`;
- `terminal.scrollback.lines`, the lines the terminal retains, and
  `terminal.selection.copying_automation`, `true` where a selection in the terminal is copied at
  once, or `false`;
- `trust.worktrees`, `true` where Zed trusts every worktree it opens, or `false`, which asks.

It also adds the extensions of its setting `extensions`, which Zed
installs on its own, by default those of the former configuration. Where the account has the theme
of `flavors.(flavor).appearance`, bound with the exception the node of the editor states in
`appearance.theme`, Zed shows One Dark or One Light as the mode of the theme, with the colors of
its palette laid over it in `experimental.theme_overrides`: the background, the text, the accent,
the border, the selection, the panels and the bars, and the states, and the icons of VS Code in
the variant of that mode; without a theme Zed retains its own colors and icons. Zed reads the region,
the keyboard, the selection and the fonts itself, since the port of the editors reads none of
them. Where the account has a region, `flavors.(flavor).region`, bound with the exception of its own
setting `region`, its `clock.hour_cycle` is the `hour_format` of Zed, `hour12` for `twelve_hour_cycle` and
`hour24` for `twenty_four_hour_cycle`; without one Zed retains its own clock. The style of the key
bindings of the keyboard of the flavor, `flavors.(flavor).input.keyboard`, bound with the exception
of its own setting `input.keyboard`, is `vim_mode` of Zed, `true` for `vim_style` and `false` for `standard_style`;
without a style Zed retains its own keys.
Where the account has
the fonts of
`flavors.(flavor).appearance.fonts`, bound with the exception the node of the editor states in
`appearance.fonts`, the font of `monospace` is the font of the buffer and the terminal and the
font of `text` the font of the interface, each with its family and its size; without them Zed
retains its own fonts.

`keymap.json` and `debug.json` are the files of `foreign_code`. `tasks.json` is
`foreign_code/tasks.json` with Zed and the pickers of the default selection of the account,
`flavors.(flavor).session.shell.selection`, instead of their placeholders, where the account has
one: it finds a file, a text or the selected text through the picker of `files` or of `lines` and
opens it in Zed. Without a selection these tasks are left out, and without a picker of `lines`,
which a selection offers only where the account has a search of text, the tasks that find a text. Where the account has a default
client of version control, `flavors.(flavor).applications.development.version_control.clients`,
the task `version control` of `foreign_code/version_control_task.json` runs its command, whichever
client it is, and the key `space g g` starts that task by its label.

Zed starts the assistants of the account, `flavors.(flavor).applications.development.assistants`, as
its agents: every assistant whose interface states an `agent_server` is a custom agent server in
`agent_servers` under the name of its adapter, with the program, the arguments and the environment
of that invocation, and an assistant without one, or an account without assistants, adds none.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry, `dev.zed.Zed.desktop`, in the channel `applications`, beside its
command.

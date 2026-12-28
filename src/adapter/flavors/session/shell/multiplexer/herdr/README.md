# Herdr

The adapter `herdr` of the port `flavors.(flavor).session.shell.multiplexer`: herdr,
and the program `herdr-ls` of `foreign_code/session_list.sh`, which the alias `tls` runs and which
lists every session with the workspace, the agent and the directory of every pane.

Its file `.config/herdr/config.toml` is its setting `configuration`, a text in the format of
herdr, empty by default, so herdr retains every default of its own. Where its user has a theme,
`flavors.(flavor).appearance.theme`, the adapter lays the `appearance` of the port over it through
`core.concern` and adds the section `theme.custom` of `foreign_code/theme.toml` after the
configuration, which fills every color herdr draws from the color of the palette of the same
meaning: the background as `panel_bg`, the shadow behind the sidebar, the surface as `surface_dim`,
the selection, the border, the rest of a border of the terminal as `overlay0`, the hint as
`overlay1`, the faint text of an inactive tab and of a label, the foreground, the subtext as
`subtext0`, the accent, the colors of an error, a success and a warning, the blue and the cyan of
the terminal as `blue` and `teal`, and the focus of a tab of the terminal as `mauve`, the color of
focus herdr gives the resizing and the selected row of its sidebar. So no color of a built in theme
of herdr shows, and the adapter names none. Only `peach` stays herdr's own: herdr 0.9.5 draws
nothing in it, and no role of the palette means orange. A configuration therefore states no
section `theme`. Without a theme, or where the exception states the theme as
`null`, herdr retains its own, and an exception without a theme of its user is an error of its
concern.

Every interactive zsh runs `foreign_code/closing_initialization.zsh` as the conclusion of its
initialization, after every other part of its start. It defines `tma`, which attaches a session by
its name or the default one. A shell inside a pane of herdr whose server has no display takes the
display whose socket is there and forgets the variables of the ssh session the server came from.
Where the `automatic_attachment` of the port is `true`, `foreign_code/attachment.zsh` follows
it: a shell outside herdr in a graphical session starts herdr instead of it, which attaches the
running session as it is or starts the server. With `false`, the default, an account starts
herdr.

The directories `.config/herdr`, where herdr retains the layout of its sessions, and
`.local/state/herdr`, where it retains its machines, persist across a boot. Its settings name the
`machines` herdr connects to over ssh, none by default. Where they name any, an invocation of the
activation runs `foreign_code/machine_registration.sh` once the entries of the home are written,
which writes every machine herdr does not know yet into its file of endpoints,
`.local/state/herdr/client/endpoints.json`, as `herdr machine add` writes it, without connecting
to the machine, so the activation succeeds the same way whether the machine is reachable or not.

Every label an assistant of the account offers in the `labels` of its interface, which the port
reads as `assistants`, becomes a command of its name in the
profile, of `label_report.sh`. Inside a pane of herdr it runs the program of the label with its own
arguments and its own input and shows what the program prints as the name of the agent of that pane, through
`herdr pane report-metadata` under the source `cymenixos-<agent>`, guarded by the agent of the
label. A name the pane shows already, alone or followed by more words, such as the account
followed by its usage, stays. Since herdr shows a name only once it knows the agent of the pane,
the command tries again every 0.2 seconds, 50 times, and ends with an error where the pane still
does not show it. Outside a pane, or where the program prints nothing, it ends at once.

Its interface offers the shell the alias `tls`. It offers its realization in the channels `shell`
and `home` of the interface linux: the conclusion of the initialization of zsh, and its programs,
files, persistent directories and invocations for the home of its user.

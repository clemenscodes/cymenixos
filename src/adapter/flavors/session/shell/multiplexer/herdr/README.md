# Herdr

The adapter `herdr` of the port `flavors.(flavor).session.shell.multiplexer`: herdr, built with the
patch `foreign_code/attach_tab.patch`, so a client started with `HERDR_ATTACH_TAB` shows that tab
while every other client keeps its own view, and the program `herdr-ls` of
`foreign_code/session_list.sh`, which the alias `tls` runs and which lists every session with the
workspace, the agent and the directory of every pane. Every file below `foreign_code` is a text of
the person, with its comments.

Its file `.config/herdr/config.toml` is `foreign_code/config.toml`, which skips the onboarding,
never checks for an update, hides the sidebar until `alt+b` shows it, puts the workspace before
the machine in every row of an agent, and binds most actions both to a key after the prefix and to
a key with `alt`. Where its user has a theme, `flavors.(flavor).appearance.theme`, the adapter adds
the section `theme`: the built in theme of herdr of the mode of that theme, `catppuccin` for dark
and `catppuccin-latte` for light, with every color of the palette laid over it in `theme.custom`,
the background, the shadow behind the sidebar, the selection, the border, the foreground, the
subtext, the accent and the colors of an error, a success and a warning. Without a theme herdr
keeps its own.

Every interactive zsh runs `foreign_code/closing_initialization.zsh` as the conclusion of its
initialization, after every other part of its start. It defines `tma`, which attaches a session by
its name or the default one. A shell inside a pane of herdr whose server has no display takes the
display whose socket is there and forgets the variables of the ssh session the server came from.
A shell outside herdr in a graphical session starts herdr in its place: where the server runs, the
shell opens a workspace of its own in its directory, shown only in its window.

The directories `.config/herdr`, where herdr keeps the layout of its sessions, and
`.local/state/herdr`, where it keeps its machines, persist across a boot. Its settings name the
`machines` herdr connects to over ssh, none by default. Where they name any, a step of the
activation runs `foreign_code/machine_registration.sh` once the entries of the home are placed,
which writes every machine herdr does not know yet into its file of endpoints,
`.local/state/herdr/client/endpoints.json`, as `herdr machine add` writes it, without connecting
to the machine, so the activation succeeds the same way whether the machine is reachable or not.

Every label another role contributes becomes a command of its name in the profile, of
`label_report.sh`. Inside a pane of herdr it runs the program of the label with its own arguments
and its own input and shows what the program prints as the name of the agent of that pane, through
`herdr pane report-metadata` under the source `cymenixos-<agent>`, guarded by the agent of the
label. A name the pane shows already, alone or followed by more words, such as the account
followed by its usage, stays. Since herdr shows a name only once it knows the agent of the pane,
the command tries again every 0.2 seconds, 50 times, and ends with an error where the pane still
does not show it. Outside a pane, or where the program prints nothing, it ends at once.

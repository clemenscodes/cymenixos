# Codex

The adapter `codex` of the port `flavors.(flavor).applications.development.assistants`:
Codex of its `package` among the programs of the account, run by `foreign_code/codex.sh` with bash as
`SHELL` on its directory `.config/codex`, which `CODEX_HOME` names in every session and which
persists across a boot of an ephemeral root. Its `config.toml` states the `model` of its settings,
the `permissions.approval`, `request` by default, as Codex has it, where the model asks when it
needs to, `untrusted_command`, where Codex asks before every untrusted command, `failure`, where
it asks once a command fails in the sandbox, or `null`, where it never asks, the
`reasoning.effort`, `minimal`, `low`, `medium`, `high` or `xhigh`, and the `permissions.sandbox`,
`read_only`, `workspace_write` or `full_access`, the effort and the sandbox left to Codex by default, and it trusts every project of its setting `trusted_projects`, each a table
of `foreign_code/project.toml` below `foreign_code/projects.toml`. `AGENTS.md` contains the
`instructions` of the role, where the role states them, and the skill `karpathy`
states the principles of coding after Andrej Karpathy.

Its interface states its `agent_server`, the server of the Agent Client Protocol that an editor
such as Zed starts: the program `codex-acp` of the `package` of its setting `agent_server`,
`codex-acp` of nixpkgs by default, which runs the program `codex` of the account as its
`CODEX_PATH`, so a session in the editor has the directory and the configuration of Codex.

Its setting `announcement`, none by default, names the package of peon-ping and the `directory`
below the home that contains its configuration and its sound packs, such as the directory a
account shares with another assistant. Where it is stated, `config.toml` notifies
`peon-codex-adapter` of every event through the line of `foreign_code/notification.toml`, and that
program, `foreign_code/peon-codex-adapter.sh`, plays the sound of the event from that directory.

Where the flavor serves notifications through `flavors.(flavor).session.desktop.notifications`,
`config.toml` turns on the notifications of its interface, the table `tui` of
`foreign_code/interface.toml`, unless its own setting `notifications`, none by default, states
`false`, and `true` without a center of notifications changes nothing. Codex states no
colors of its own: it draws with the colors of the terminal it runs in, so it follows the theme of
the flavor through the palette of the terminal.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.

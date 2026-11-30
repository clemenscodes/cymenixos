# Codex

The adapter `codex` of the port `flavors.(flavor).applications.development.assistants.(assistant)`:
Codex of its `package` among the programs of the person, run by `foreign_code/codex.sh` with bash as
`SHELL` on its directory `.config/codex`, which `CODEX_HOME` names in every session and which
persists across a boot of an ephemeral root. Its `config.toml`, `foreign_code/config.toml`, selects
the model `gpt-5.5-codex` with the highest effort of reasoning, requests no approval, runs without a
sandbox, and trusts every project of its setting `trusted_projects`, each a table of
`foreign_code/project.toml` below `foreign_code/projects.toml`. `AGENTS.md` contains the
`instructions` of the role, where the role states them, and the skill `karpathy`
states the principles of coding after Andrej Karpathy.

Its interface states its `agent_server`, the server of the Agent Client Protocol that an editor
such as Zed starts: the program `codex-acp` of the `package` of its setting `agent_server`,
`codex-acp` of nixpkgs by default, which runs the program `codex` of the person as its
`CODEX_PATH`, so a session in the editor has the directory and the configuration of Codex.

Its setting `announcement`, none by default, names the package of peon-ping and the `directory`
below the home that contains its configuration and its sound packs, such as the directory a
person shares with another assistant. Where it is stated, `config.toml` notifies
`peon-codex-adapter` of every event through the line of `foreign_code/notification.toml`, and that
program, `foreign_code/peon-codex-adapter.sh`, plays the sound of the event from that directory.

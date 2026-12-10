# Assistants

The port `flavors.(flavor).applications.development.assistants`, an `Option`: the assistants that
write code beside a person, so a person runs Claude Code, Codex and OpenCode at the same time, a
list of adapters side by side: its node selects them by their names in `adapter`, such as `adapter =
[ "claude_code" ];`, and keeps the settings of each under `adapters.<name>`, and every adapter it
selects is an instance of its own at `adapters.<name>`.

Every assistant reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
where the flavor has one. The setting `appearance` is the exception of the appearance for the
assistants: every field of the theme, the cursor and the fonts it states replaces that of the flavor
for them alone, and none is stated by default. The setting `instructions` is the text every
assistant of the person reads as the instructions of its user, such as `CLAUDE.md` or `AGENTS.md`,
or none, the default.

Its interface states the `agent_server` of an assistant, the `invocation` of `core.process` that
starts the assistant as a server of the Agent Client Protocol, which an editor starts and talks to
over its standard input and output, or none where the assistant offers no such server. A port whose
program runs the assistants of a person depends on `type.map (type.adapter
ports.flavors.applications.development.assistants)` and reads the agent server of every assistant by
the name of its adapter.

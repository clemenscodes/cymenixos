# Assistants

The port `flavors.(flavor).applications.development.assistants.(assistant)`, an `Option`: every
assistant that writes code beside a person, each an entry with its adapter, side by side, so a
person runs Claude Code, Codex and OpenCode at the same time.

An assistant reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`,
where the flavor has one. Its setting `appearance` is the exception of the appearance for every
assistant: every field of the
theme, the cursor and the fonts it states replaces that of the flavor for that assistant alone, and
none is stated by default. Its setting `instructions` is the text every assistant of the person
reads as the instructions of its user, such as `CLAUDE.md` or `AGENTS.md`, or none, the default.

Its interface states the `agent_server` of an assistant, the `invocation` of `core.process` that
starts the assistant as a server of the Agent Client Protocol, which an editor starts and talks to
over its standard input and output, or none where the assistant offers no such server. A port
whose program runs the assistants of a person depends on
`type.option (type.collection ports.flavors.applications.development.assistants)` and reads the
agent server of every assistant in its `interfaces` by the name of its entry.

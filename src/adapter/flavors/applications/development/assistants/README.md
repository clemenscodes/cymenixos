# Assistants

The port `flavors.(flavor).applications.development.assistants`, an `Option`: the assistants that
write code beside an account, so an account runs Claude Code, Codex and OpenCode at the same time, a
list of adapters side by side: its node selects them by their names in `adapter`, such as `adapter =
[ "claude_code" ];`, and retains the settings of each under `adapters.<name>`, and every adapter it
selects is an instance of its own at `adapters.<name>`.

The port depends on no port. An assistant whose program takes the theme of the appearance, such as
`claude_code` and `opencode`, reads `flavors.(flavor).appearance.theme` itself, with the exception
of the appearance in its own setting `appearance`, and an assistant that announces its events on the
desktop, such as `claude_code` and `codex`, reads the notifications of its session,
`flavors.(flavor).session.desktop.notifications`, itself, with its own setting `notifications`,
a boolean, none by default. The setting `instructions` is the text every
assistant of the account reads as the instructions of its user, such as `CLAUDE.md` or `AGENTS.md`,
or none, the default.

Its interface states the `agent_server` of an assistant, the `invocation` of `core.process` that
starts the assistant as a server of the Agent Client Protocol, which an editor starts and talks to
over its standard input and output, or none where the assistant offers no such server. A port whose
program runs the assistants of an account depends on `type.map (type.adapter
ports.flavors.applications.development.assistants)` and reads the agent server of every assistant by
the name of its adapter.

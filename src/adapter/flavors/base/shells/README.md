# Shells

The port `flavors.(flavor).base.shells.(shell)`: the configuration a login shell reads for every
account that logs in with it. Every entry is one shell with its adapter, and its
`program_directories`, such as `$HOME/.local/bin`, come before every other directory of the `PATH`
of that shell, in their order.

It depends on the prompt of the flavor, `flavors.(flavor).session.shell.prompt`, which a shell
renders as the prompt of every account that states none of its own. Its setting `prompt` is a
boolean, `true` by default, which follows that concern, so `prompt = false` retains the prompt of the
shell itself.

It receives `terminal_variables`, the names of the variables that a tool reads to find the terminal
of the shell, such as the variable through which an agent of keys asks for a PIN on that terminal.
Every shell sets each of them to its terminal in every interactive session, so the tool states the
name and no shell knows the tool.

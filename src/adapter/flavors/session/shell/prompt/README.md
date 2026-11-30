# Prompt

The port `flavors.(flavor).session.shell.prompt`: the prompt every interactive shell of a person
shows. Its interface offers its `rendering`, the invocation of `core.process`, a program with its
arguments, that prints the prompt for the working directory, so another program of the person,
such as a manager of files, shows the same prompt in its own header.

It reads the theme of the appearance of its user, `flavors.(flavor).appearance.theme`, where the
flavor has one, and its setting `appearance` is the exception of the appearance of
`core.appearance` for it alone, which its adapter lays over the theme through `core.concern.binding`.

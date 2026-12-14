# OpenCode

The adapter `opencode` of the port
`flavors.(flavor).applications.development.assistants`: OpenCode of its `package`
among the programs of the account.

Where the flavor has a theme, OpenCode shows it: `foreign_code/palette.json` filled with the
colors of its palette: the accent for the primary color, the active border, the headings, the links and
the keywords, the highlight for the secondary accent, the text of links and the functions, the
foreground for the text, the subtext for muted text, comments and the context of a difference, the
background, the shadow and the selection for the panels and the elements, the border for borders
and line numbers, and the states for errors, warnings, successes and the lines a difference adds
and removes. The file is `.config/opencode/themes/palette.json`, and
`.config/opencode/tui.json` selects it as the theme of the terminal of OpenCode. Without a theme,
OpenCode shows its own.

The theme it reads is the theme of the flavor, `flavors.(flavor).appearance.theme`, which it reads
itself, in which the exception of its own setting `appearance` replaces every field it states,
through `core.concern`, so an account states another theme for OpenCode alone in its settings.

Where the role states its `instructions`, they are `.config/opencode/AGENTS.md`, which OpenCode
reads as the instructions of its user.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.

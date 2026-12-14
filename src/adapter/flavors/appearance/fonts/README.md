# Fonts

The port `flavors.(flavor).appearance.fonts`: the fonts every program of a flavor shows, defined
once, so an account that changes a font changes it for every program. A font serves a use, and every
use is a port of its own below this one, whose adapter is the family of the font: `text`, the
font of text, `monospace`, the font of code and of terminals, `symbols`, the font of symbols
and emoji, and `serif`, the font of text with serifs. A program names the use it needs and reads its family and its size there.

The adapter of this port makes the fonts of every use reachable for every program and prefers
each family for its use, so a program that requests a generic family, such as `monospace`,
receives the family of its use. It depends on the four uses, each an option, and needs none of
them.

Every port that reads a font names it by one nested name, `fonts.text`, `fonts.monospace`,
`fonts.symbols` or `fonts.serif`, in its dependencies, this port as well, so the same font has the same name
everywhere.

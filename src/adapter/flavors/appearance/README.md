# Appearance

How every program of an account looks, defined once, so an account that changes the theme or a font
changes it for every program and states an exception only where a program differs: the `theme`
with its palette, the `cursor`, the `icons`, the `fonts` of every use, and the `toolkits`, which
bring the appearance to every program built with them.

Every port below it is a role of a user: its node in a flavor is the appearance of every user, and
an entry of `preferences.(user)` states what one user prefers, such as
`preferences.alice.appearance.fonts.monospace.size = 14`. A program of a user reads the appearance
of that user through the ports of its dependencies.

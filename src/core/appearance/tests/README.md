# The cases of the appearance

Every case checks a structure of the appearance against a value or fills it with its defaults:
the palette, the font, the settings of a font and the exception of a role, whose every field is
left out by default and whose theme, cursor, icons and fonts it declines with `null`, never a field
`presence`, and compares the outcome with its expectation. A feature of a font is a boolean.
The nearest color is the name whose red, green and blue come closest to a color, an exact color in
capitals as well, and the first name in order where two colors are as close.

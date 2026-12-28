# Theme

The port `flavors.(flavor).appearance.theme`: the theme every program of a flavor shows, defined
once, so an account that changes it changes it for every program. The theme is the adapter, and the
adapter states its own variants. The port has one setting, its `shape`, the `corner_radius` in
pixels of every themed surface, none by default, so a program retains its own rounding. Its
interface offers what every program reads of it:

- its `name`, such as `Catppuccin Macchiato`;
- its `mode`, `dark_mode` or `light_mode`;
- its `palette`, every color a program reads by its role: the `background` of a window, the
  `foreground` of its text, the `accent`, the `selection`, the `surface`, the raised background
  of a toolbar, a tab strip or an input field, a faint `border`, the `shadow`, the darkest color,
  which inverted text uses, the `subtext`, a faint text, the `hint`, a text fainter still, such
  as the label of an inactive tab, the `highlight`, the `overlay`, a
  translucent color in the form `#rrggbbaa` that dims what a surface on top of it covers, the
  `states` `error`, `success` and `warning`, and the colors of a `terminal`: its sixteen colors,
  eight `regular_colors` and eight `bright_colors`, the `borders` and the `tabs` of its windows,
  the `focus` and the `rest`, and the colors of its `marks`; every other color is in the form
  `#rrggbb`;
- its `shape`, the corner radius of the port.

The theme states no name a program looks a variant of its own up by, no family, no variant and
no name of an accent: a program that offers a fixed set of variants or accents, such as a toolkit,
an icon theme or a greeter, picks the one nearest to the palette and the mode through
`core.appearance.nearest_color`, so it knows no adapter of the theme. The theme knows no program. Every program renders its own format from the palette and the mode,
or retains its own default where its format takes no colors. A role that retains the native look of
its program states `theme = null` in its exception `appearance`.

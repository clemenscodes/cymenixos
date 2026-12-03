# Theme

The port `flavors.(flavor).appearance.theme`: the theme every program of a flavor shows, defined
once, so a person who changes it changes it for every program. It has no settings: the theme is
the adapter, and the adapter states its own variants. Its interface offers what every program
reads of it:

- its `name`, such as `Catppuccin Macchiato`;
- its `mode`, `dark_mode` or `light_mode`;
- its `palette`, every color a program reads by its role: the `background` of a window, the
  `foreground` of its text, the `accent`, the `selection`, a faint `border`, the `shadow`, the
  darkest color, which inverted text uses, the `subtext`, a faint text, the `highlight`, the
  `states` `error`, `success` and `warning`, and the colors of a `terminal`: its sixteen colors,
  eight `regular_colors` and eight `bright_colors`, the `borders` and the `tabs` of its windows,
  the `focus` and the `rest`, and the colors of its `marks`.

The theme knows no program. Every program renders its own format from the palette and the mode,
or keeps its own default where its format takes no colors.

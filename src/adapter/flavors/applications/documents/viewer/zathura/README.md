# Zathura

The adapter `zathura` of the port `flavors.(flavor).applications.documents.viewer`: zathura with its
plugins, from the package of its settings, `zathura` of nixpkgs by default, a program of the account.
It is started as `zathura`, its interface names the media type of PDF, and its desktop entry is
`org.pwmt.zathura-pdf-mupdf.desktop`, which the package ships for PDF.

Its file `.config/zathura/zathurarc` in the home starts with the colors of the palette of the theme
of the appearance, with the exception of the appearance of its node laid over it, where the account
has a theme, `foreign_code/colors.zathurarc` filled with that palette. The options follow. Where the
account has a monospace font, `flavors.(flavor).appearance.fonts.monospace`, its family and size
become the `font` of zathura, with the exception of the font of its node laid over it, and an
exception that is `null` leaves zathura its own font, `monospace normal 9`. Every
other option retains the default of zathura until the account states it: the `target` of the
`selection` of the port, the `padding` of the settings, `horizontal_edges` and `vertical_edges` for the `page`,
1 pixel each, and for the `status_bar`, 8 and 2 pixels, and synctex, which is on. Where the settings
name the `command` of `synctex`, the command a click with synctex runs, such as `nvim --headless -c
"VimtexInverseSearch %{line} '%{input}'"`, it becomes the command of the inverse search. Without it,
the `position` of the default editor of `flavors.(flavor).applications.text.editors`, which zathura
reads itself, becomes that
command, its `@file@` and `@line@` replaced by the `%{input}` and `%{line}` of zathura, and without
an editor that states a position zathura runs none. The `editor` of `synctex`, `true` by
default, or `false`, declines the position of the editor, so zathura runs no inverse search the
account did not state. Its `sandbox` is `restriction` by default, the sandbox `normal` of zathura,
which forbids printing and the inverse search, or `strict_restriction`, its sandbox `strict`, or
`null`, its sandbox `none`. Last come the `bindings`, a map from a key to the command of zathura it runs, such
as `d = "scroll half-down";`, none by default.

It supports the interface `linux` of the system and offers its realization in the channels
`applications` and `home` of that interface, its desktop entry, `org.pwmt.zathura-pdf-mupdf.desktop`, in the channel `applications`, beside its
command.

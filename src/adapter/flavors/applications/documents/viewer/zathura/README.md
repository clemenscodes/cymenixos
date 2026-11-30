# Zathura

The adapter `zathura` of the port `flavors.(flavor).applications.documents.viewer`: zathura with
its plugins, from the package of its settings, `zathura` of nixpkgs by default, a program of the
person. It is started as `zathura`, and its interface names the desktop entry
`org.pwmt.zathura-pdf-mupdf.desktop`, which the package ships for PDF, and the media type of PDF.

Its file `.config/zathura/zathurarc` in the home starts with the colors of the palette of the theme
of the appearance, with the exception of the appearance of its node laid over it, where the person
has a theme, `foreign_code/colors.zathurarc` filled with that palette, then the text of
`foreign_code/zathurarc`: it runs without
the sandbox, pads the pages by one pixel and the status bar by none, copies a selection to the
clipboard and turns synctex on. The keys `u` and `d` scroll half a page, `D` toggles the page mode,
`r` reloads, `R` rotates, `K` and `J` zoom in and out, `i` recolors, `p` prints, and `g` goes to the
top. Where the person has a default editor of `flavors.(flavor).applications.text.editors`, the
line of `foreign_code/synctex_editor` follows, with the command of that editor in place of
`@editor@`: a click with synctex goes to the inverse search of VimTeX in that editor. Without a
default editor the line is left out.

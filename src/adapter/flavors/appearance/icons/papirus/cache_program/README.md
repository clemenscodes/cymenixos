# Cache program

The program `icon-cache`, which the adapter `papirus` offers the root of its flavor as one of
its `program_caches`: the platform runs it with the path of the environment of its programs as its
first argument, once every program is in that environment. Every theme of icons below
`share/icons` that several programs fill, or that one program fills without a cache of its own,
receives a new `icon-theme.cache` from `gtk-update-icon-cache` over all of its icons, so a program
finds an icon without reading every directory of the theme. A theme of one program is a link into
that program, which the program replaces by a directory of links to the files of the theme before
it writes the cache there; a theme of one program with its own cache retains it.

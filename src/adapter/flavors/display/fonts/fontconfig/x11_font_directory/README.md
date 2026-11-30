# X11 font directory

The font directory of X11, `share/X11/fonts`: a link to every font file of the packages it
receives, decompressed where it was compressed, with the indexes `fonts.scale` and `fonts.dir`
that `mkfontscale` and `mkfontdir` write and the aliases of `font-alias`, so
Xwayland and every client of the core fonts of X11 find them.

# Swayimg

The adapter `swayimg` of the port `flavors.(flavor).applications.images.viewer`: swayimg,
started as `swayimg` from `swayimg.desktop`, the viewer of JPEG, PNG, GIF, WebP, BMP, TIFF, AVIF,
HEIF, HEIC, SVG, PPM, PBM and TGA images. `foreign_code/swayimg.desktop` becomes its own entry in
`.local/share/applications` of the home, which names these types in place of the entry of the
package. `foreign_code/init.lua` becomes `.config/swayimg/init.lua`: it loads the other images of
the directory of the opened file, so they can be browsed, moves through them and through the gallery
with the keys of vi, `g` to the first and `G` to the last, and quits on `q`.

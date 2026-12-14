# Cache

The cache of fontconfig for the directories `share/fonts` of the font packages it receives, built
with the generation by `fc-cache`. A directory of the store never changes, and every one has the
same time of its last change, so fontconfig finds the cache valid on the machine and reads no font
file to list the fonts, and no start of the machine builds a cache anew.

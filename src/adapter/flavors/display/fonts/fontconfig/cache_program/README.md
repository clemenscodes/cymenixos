# Cache program

The program `font-cache`, which the adapter `fontconfig` offers the root of its flavor as one of
its `program_caches`: the platform runs it with the path of the environment of its programs as its
first argument, once every program is in that environment. Where the environment brings fonts below
`share/fonts`, it writes the cache of fontconfig for them at the path it receives as `font_cache`,
the `cache_directory` of the family `fontconfig_family`, so fontconfig reads no font file to list them and neither the
activation nor the start of a program builds a cache.

`fc-cache` names every file of a cache by the path of its directory, and fontconfig accepts a cache
only where the time of change of every directory equals the one the cache records. So the program
first gives every directory below `share/fonts` the time of change of the store, the second 1, and
then builds the cache under a root of its own whose `usr` is the environment, with
`fc-cache --sysroot`: every cache file is named by the path without that root, so the cache built
for `<root>/usr/share/fonts` is the cache of `/usr/share/fonts` on the machine. Its configuration
for that run lives inside the root, since `fc-cache` would put the root in front of a configuration
outside it, and is `foreign_code/fonts.conf`, which names `/usr/share/fonts` and the cache.

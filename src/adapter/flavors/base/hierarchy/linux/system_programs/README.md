# System programs

The one environment of the store that becomes the programs below `/usr` of a flavor: every program
a port contributes, the packages of the userland and the loader of the platform, with `sbin`
merged into `bin`, where every program of `sbin` keeps its name, without the units of systemd
that packages bring below `lib/systemd`, `share/systemd` and `etc/systemd`, the database of media
types and of desktop entries built, the cache of every theme of icons written, and, where the
programs bring fonts below `share/fonts`, the cache of fontconfig for them written at the path the
hierarchy receives as `cymenixos.linux.paths.font_cache`, so a program finds what it
expects below `/usr/share` and fontconfig reads no font file to list them. `fc-cache` builds that
cache under a root of its own whose `usr` is the environment, after every directory below
`share/fonts` has the time of change of the store, so fontconfig finds the cache valid for
`/usr/share/fonts` on the machine. Its configuration for that run is `foreign_code/fonts.conf`. Every program of the
`program_caches` the hierarchy receives runs last, with the path of the environment as its
argument, so a port that brings the tool of a cache builds it into the environment.

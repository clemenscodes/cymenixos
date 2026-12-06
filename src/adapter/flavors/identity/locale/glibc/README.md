# Glibc

The adapter `glibc` of the port `flavors.(flavor).identity.locale`. It provides the archive of
every locale of glibc as a program of the hierarchy, so the archive appears at
`/usr/lib/locale/locale-archive`, and it writes `/etc/locale.conf` with the `language_tag` of the
port for `LANG` and for every category of the locale. Every session receives the same variables
and `LOCALE_ARCHIVE`, which names that archive, since the glibc of nixpkgs looks for its archive
in its own store path unless the variable names another. Its interface states the `language_tag` and that
archive.

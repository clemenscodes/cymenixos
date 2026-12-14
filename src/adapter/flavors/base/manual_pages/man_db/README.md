# Man-db

The adapter `man_db` of the port `flavors.(flavor).base.manual_pages`: `man` of man-db, for the
interface `linux` of the kernel. It offers its realization in the channel `root` of the interface
`linux`: man-db as a program, a request for the output `man` of every program of the root, so
their pages appear below `/usr/share/man`, and `/etc/man_db.conf`, which maps the programs of
`/usr/bin` to those pages.

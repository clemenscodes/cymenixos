# Man-db

The adapter `man_db` of the port `flavors.(flavor).base.manual_pages`: `man` of man-db. It offers
man-db as a program, requests the output `man` of every program of the hierarchy, so their pages
appear below `/usr/share/man`, and writes `/etc/man_db.conf`, which maps the programs of
`/usr/bin` to those pages.

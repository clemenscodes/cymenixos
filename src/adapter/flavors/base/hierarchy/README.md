# Hierarchy

The port `flavors.(flavor).base.hierarchy`: the file hierarchy of a flavor, its programs below
`/usr`, its files in `/etc`, its links, directories, groups, accounts and privileged programs, and
the plans of its activation and of its switch. It receives this work from every other port, of its
flavor and of `system`, and it takes the shell at `/bin/sh`, the basic tools and the commands of its
plans from the userland of its flavor. Its interface states the entries of the generation of the
flavor, its kernel, its initramfs and its parameters. Its settings are the programs without
configuration and the files of configuration a machine states itself. The platform adds the
manifest, so the generation of a flavor is complete.

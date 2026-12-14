# StevenBlack

The adapter `stevenblack` of the port `flavors.(flavor).network.names.block_lists`: the hosts
files of the project StevenBlack, which map every name of a list to the address `0.0.0.0`. Every
category of the port names one file of the package `stevenblack-blocklist`: `advertising` its
unified list, which contains the names of adware and of malware as well, and `fake_news`,
`gambling`, `pornography` and `social_media` the extensions of the project, each without the
unified list.

The adapter offers every file of its categories as a table of host names in the channel `root` of
the interface `linux`, and `/etc/hosts` joins them. The name service switch reads `/etc/hosts` through its source
`files` before it queries `dns`, so a name of a list never reaches the nameservers that
`/etc/resolv.conf` lists, whichever adapter of `flavors.(flavor).network.names.resolution` writes
it.

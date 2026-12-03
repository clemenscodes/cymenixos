# The name service switch

The text of `/etc/nsswitch.conf` from the host name sources the hierarchy receives. Every database
reads its files, and the line `hosts` queries `files` first, so `/etc/hosts` always wins, then every
received source once, in the order of its first arrival, then `dns`.

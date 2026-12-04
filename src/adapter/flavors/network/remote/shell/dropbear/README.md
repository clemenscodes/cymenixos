# Dropbear

The adapter `dropbear` of the port `flavors.(flavor).network.remote.shell`: dropbear as one
service `dropbear-<port>` for every port of `ports`, in the foreground, for a system that lives in
memory and only serves its owner, such as the system of a deployment over SSH. It admits root
alone, with the keys of `authorized_keys.root` in `/root/.ssh/authorized_keys`, without passwords
and without the forwarding of ports and agents, and the keys of any other account are an error at
`authorized_keys`, since such a system has no other account to log in to. Its service runs with the `PATH` `/usr/local/bin:/usr/bin` of the hierarchy, which dropbear
hands to every session, so a command over SSH finds the programs of the machine. It opens every
port in the firewall.

Every activation creates the host key at the `file` of the `host_key` of the port, if it is absent
or empty, with `dropbearkey`, so a system that lives in memory has a host key of its own at every
start, which no other host shares.

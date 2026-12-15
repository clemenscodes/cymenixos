# Dropbear

The adapter `dropbear` of the port `flavors.(flavor).network.remote.shell`: dropbear as one
service `dropbear-<port>` for every port of `ports`, in the foreground, for a system that lives in
memory and only serves its owner, such as the system of a deployment over SSH. It admits root
alone, with the keys of `authorized_keys.root` in `/root/.ssh/authorized_keys`, with `-s` and so
without passwords where the `login` of the port refuses them, its default, and, by default, without the forwarding of ports and agents. Its setting `remote_forwarding` is `false` by
default, `-j -k`, or `true`, `-j` alone, so a client may forward a socket of its own to the
system, such as the socket of pcscd through which a deployment decrypts the keys of a machine
with the card of the owner, while the system forwards nothing to the client. The keys of any
other account are an error at
`authorized_keys`, since such a system has no other account to log in to. Its service runs with
the `PATH` `/usr/local/bin:/usr/bin` of the root of its flavor, which dropbear
hands to every session, so a command over SSH finds the programs of the machine. It opens every
port through the channel `firewall` of the interface `linux`.

Every activation creates the host key at the `file` of the `host_key` of the port, or at
`/etc/dropbear/dropbear_ed25519_host_key` where the port names none, if it is absent or empty, with
`dropbearkey`, so a system that lives in memory has a host key of its own at every start, which no
other host shares. Where that file contains a private key in the format of OpenSSH, such as the key a
deployment seeds into the system in memory so it knows the key it admits, the activation converts
it to the format of dropbear with `dropbearconvert`, and dropbear presents that key. Dropbear
listens on its ports on every address of IPv4 and IPv6 alike, since it names no address. It offers its services in the channel `services` and its program, files and the
invocation of the phase `transition` that creates the key in the channel `root` of the interface `linux`.

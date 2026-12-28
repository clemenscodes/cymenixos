# OpenSSH

The adapter `openssh` of the port `flavors.(flavor).network.remote.shell`: `sshd` as the
service `sshd`, in the foreground, on the `ports` of the port, with the account `sshd` for its
privilege separation and the service `sshd` of the authentication for PAM. Its configuration
is `/etc/ssh/sshd_config`, the text of `foreign_code/sshd_config` with the settings instead
of its words between `@`: keys only unless `login.password` of the port is `true` instead of
`false`, no principals file, no lookup of client names, the curated algorithms of OpenSSH, and
the authorized keys of every account in `/etc/ssh/authorized_keys.d`. It opens every port
through the channel `firewall` of the interface `linux`. The `known_hosts` of the settings are `/etc/ssh/ssh_known_hosts`, and `/etc/ssh`
retains the mode 0755, so that `sshd` reads the authorized keys as the account that logs in.

Where its setting `private_host_key` states a secret, such as
`private_host_key = ./ssh_host_ed25519.age`, the adapter offers it as the secret
`remote_shell/host_key` with the `file` of the `host_key`, or the location the adapter retains the key at
by default, as its `provision_path`, so the start writes the key there before the service runs, and
the unlocking of a disk that serves the same key reads it from that path. It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`, as a `required_map`, so a flavor without one is an error at the adapter, whether or not it states a secret, and it reads the path of a secret from the publication of the adapter of the secrets that claims it.

Every activation creates the host key at the `file` of the `host_key` of the port, or at
`/etc/ssh/ssh_host_ed25519_key` where the port names none, if it is
absent or empty, in a directory of the mode 0755 and with the `comment` of the `host_key`, and
writes it to its disk at once with `sync`, since a file system such as btrfs commits a new file only
after half a minute, and a machine that stops before would come up with another key and every
client would refuse it as a changed host. It also writes `/etc/ssh/moduli` with the moduli the package ships that reach `minimum_modulus_bits`.

Its setting `login.root` is `null` by default, so root is never a login over the network and
an account reaches the authority of the machine through its grants alone, and the authorized keys
of root are refused as an error at `authorized_keys.root`; with `key` root logs in with its key
alone, and with `password` with its password as well. Its setting `login.keyboard_interaction`
is `false` by default, since through PAM it asks for the password that `login.password` refuses,
or `true`. Its setting `authorized_keys.home_files` is `true` by default, so `sshd`
reads `~/.ssh/authorized_keys` of an account beside the declared keys, as OpenSSH does, or
`false`, so only the declared keys log in.

Its setting `forwarding` follows OpenSSH by default: `local_ports` and `remote_ports`, the forwarding of ports, and
`agent` forwarding are `true`, the forwarding of ports to other hosts as a `gateway` and of the
`display` of X11 are `false`, and `socket.removal` is `false`, so a forwarded socket never
replaces a file at its path. With `true`, a forwarded socket replaces the socket a dropped
connection left at its path, such as the forwarded gpg-agent of an account. The adapter offers its
service in the channel `services`, its service of PAM in the channel `authentication`, and its
program, account, files and the invocation of the phase `transition` that prepares its keys in
the channel `root` of the interface `linux`.

It offers the probe `host_key` in the channel `probes`, which records the public half of the host key beside the key at the first start and expects every later start to find the same key.

Where the remote shell declares a `private_host_key`, it never generates a key: `prepare-ssh`
reports an error where the provisioned key is missing, and `sshd-start` leaves sshd unstarted
without a host key, since a machine has one host key alone. Only a remote shell without a declared
key generates one at its first start.

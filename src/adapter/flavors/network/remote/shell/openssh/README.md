# OpenSSH

The adapter `openssh` of the port `flavors.(flavor).network.remote.shell`: `sshd` as the
service `sshd`, in the foreground, on the `ports` of the port, with the account `sshd` for its
privilege separation and the service `sshd` of the authentication for PAM. Its configuration
is `/etc/ssh/sshd_config`, the text of `foreign_code/sshd_config` with the settings in place
of its words between `@`: keys only unless `login.password` of the port is `acceptance` instead of
`refusal`, no principals file, no lookup of client names, the curated algorithms of OpenSSH, and
the authorized keys of every account in `/etc/ssh/authorized_keys.d`. It opens every port in
the firewall. The `known_hosts` of the settings are `/etc/ssh/ssh_known_hosts`, and `/etc/ssh`
keeps the mode 0755, so that `sshd` reads the authorized keys as the account that logs in.

Every activation creates the host key at the `file` of the `host_key` of the port, if it is
absent or empty, in a directory of the mode 0755 and with the `comment` of the `host_key`, and
writes it to its disk at once with `sync`, since a file system such as btrfs commits a new file only
after half a minute, and a machine that stops before would come up with another key and every
client would refuse it as a changed host. It also writes `/etc/ssh/moduli` with the moduli the package ships that reach `minimum_modulus_bits`.

Its setting `login.root` is `refusal` by default, so root is never a login over the network and
an account reaches the authority of the machine through its grants alone, and the authorized keys
of root are refused as an error at `authorized_keys.root`; with `key` root logs in with its key
alone, and with `acceptance` with its password as well. Its setting `login.keyboard_interaction`
is `refusal` by default, since through PAM it asks for the password that `login.password` refuses,
or `acceptance`. Its setting `authorized_keys.home_files` is `acceptance` by default, so `sshd`
reads `~/.ssh/authorized_keys` of an account beside the declared keys, as OpenSSH does, or
`refusal`, so only the declared keys log in.

Its setting `forwarding` follows OpenSSH by default: `local` and `remote` forwarding of ports and
`agent` forwarding are `admission`, the forwarding of ports to other hosts as a `gateway` and of
the `display` of X11 are `refusal`, and `socket.leftover` is `preservation`, so a forwarded socket
never replaces a file at its path. With `removal`, a forwarded socket replaces the socket a dropped
connection left at its path, such as the forwarded gpg-agent of a person.

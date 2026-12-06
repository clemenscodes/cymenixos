# OpenSSH

The adapter `openssh` of the port `flavors.(flavor).network.remote.shell`: `sshd` as the
service `sshd`, in the foreground, on the `ports` of the port, with the account `sshd` for its
privilege separation and the service `sshd` of the authentication for PAM. Its configuration
is `/etc/ssh/sshd_config`, the text of `foreign_code/sshd_config` with the settings in place
of its words between `@`: keys only unless `login.password` of the port is `acceptance` instead of
`refusal`,
no login as root at all, so an account reaches the authority of the machine through its grants
alone, no principals
file, no forwarded gateway ports, a forwarded socket that replaces a socket a dropped connection
left at its path, such as the forwarded gpg-agent of a person, no lookup of client names, the
curated algorithms of OpenSSH,
and the authorized keys of every account in `/etc/ssh/authorized_keys.d`. It opens every port in
the firewall. The `known_hosts` of the settings are `/etc/ssh/ssh_known_hosts`, and `/etc/ssh`
keeps the mode 0755, so that `sshd` reads the authorized keys as the account that logs in.

Every activation creates the host key at the `file` of the `host_key` of the port, if it is
absent or empty, in a directory of the mode 0755 and with the `comment` of the `host_key`, and
writes it to its disk at once with `sync`, since a file system such as btrfs commits a new file only
after half a minute, and a machine that stops before would come up with another key and every
client would refuse it as a changed host. It also writes `/etc/ssh/moduli` with the moduli the package ships that reach `minimum_modulus_bits`.

The authorized keys of root are refused as an error at `authorized_keys.root`: root is never a
login over the network, whatever key it keeps.

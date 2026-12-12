# Podman

The adapter `podman` of the port `flavors.(flavor).virtualization.containers.(engine)`, with the
podman of its `package`, that of nixpkgs by default, whose programs the hierarchy offers. Podman
runs every container from its own process, without a daemon, so its service only serves the
interface of the API that docker defines, for the programs that use it.

Every flavor with podman receives the real files of `/etc/containers`: `policy.json`, the default
policy of skopeo, which admits every image; `registries.conf`, whose registries for an image
without a registry are the `registries.search` of its settings, `docker.io` and `quay.io` by
default; and `registries.conf.d/000-shortnames.conf`, the short names of the images
of `containers-shortnames`.

With the authority of the account, the services of every account serve the interface at the
first login of the account, at `$XDG_RUNTIME_DIR/podman/podman.sock`, and find the privileged
`newuidmap` and `newgidmap` below `/usr/bin`. With the authority of the machine, the service
`podman` of the init serves it at `/run/podman/podman.sock`, which only the authority of the machine
reaches, and the default network of the machine is the file `/etc/containers/networks/podman.json`,
the text of `foreign_code/podman.json` with the settings. Its `network` names the `bridge`,
`podman0` by default, and its `name_resolution`, an `omission` by default, as podman has it, or an
`activation`, on which the containers of that network resolve the names of each other. The
`subnets` of the engine are its subnets, `10.88.0.0/16` with the gateway `10.88.0.1` where it
states none, and a subnet of IPv6 among them enables IPv6. The adapter hands the bridge to the
firewall, which forwards the traffic of the containers and admits their requests for addresses and
names on it, and the firewall admits port 53 of UDP and TCP on every interface whose name begins
with `podman`, where the server of names of podman responds to the networks podman creates.
Since no account reaches that socket, the adapter hands nothing of the machine to anyone and needs
no acknowledgement.

Where the engine of the machine prunes, the task scheduler receives the task
`container_pruning_<engine>`, which runs `podman system prune --force` with the flags of the
`pruning` of the port, at its time.

Where its `docker_compatibility` is `emulation` instead of `absence`, its default, the hierarchy
offers the command `docker` as a link to `podman`, and with the authority of the machine the link
`/run/docker.sock` leads to the socket of podman.

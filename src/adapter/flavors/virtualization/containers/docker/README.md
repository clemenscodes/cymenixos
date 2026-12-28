# Docker

The adapter `docker` of the port `flavors.(flavor).virtualization.containers.(engine)`, with the
docker of its `package`, that of nixpkgs by default, whose programs it offers in the channel `root`
of the interface `linux`. Its services it offers in the channel `services` for the machine and in
the channel `account_services` for the accounts.

With the authority of the account, the services of every account start `dockerd-rootless` at its
first login, which runs the containers of the account in its user namespaces and finds the
privileged `newuidmap` and `newgidmap` below `/usr/bin`. The client of an account reaches its
daemon once `DOCKER_HOST` names `unix://$XDG_RUNTIME_DIR/docker.sock`.

With the authority of the machine, `dockerd` runs as the service `docker` of the init with the
file `/etc/docker/daemon.json`, the text of `foreign_code/daemon.json` with the settings: its socket
is `/run/docker.sock`, owned by the group `docker`, which the adapter adds to the machine, and its
containers log to files below `/var/lib/docker`, the directory of its state with the mode 0710.
Where its `restoration` is `true` instead of `false`, its default, the containers
go on running while the daemon restarts, so a switch leaves them alone. Where the engine states
a subnet in its `network`, the bridge `docker0` takes its gateway and its prefix as its address, and
a second subnet or a subnet of IPv6 is an error, since `docker0` takes a single address of IPv4. The daemon finds `modprobe` of kmod for the modules of its networks, and the
adapter offers the bridge `docker0` in the channel `firewall`, so the firewall forwards the traffic of the containers and
admits their requests for addresses and names on it.

Where the engine of the machine prunes, the adapter offers in the channel `tasks` the task
`container_pruning_<engine>`, which the adapter renders itself: it runs `docker system prune
--force` at the time of the `pruning` of the port, with `--all` where its `images` are `all`,
`--volumes` where its `volume_removal` is `true`, and `--filter until=<seconds>s` where it states an
`age`. Since `docker system prune` applies no age to volumes, an age beside a `volume_removal` is an error
at `pruning.age`.

## The escalation

The socket of docker knows no lesser access: every member of the group `docker` administers the
engine and so acts with the authority of the machine. Who is a member is never fixed here: the
adapter offers in the channel `authorization` of the interface `linux` the realization that the group
`docker` realizes the action `administer` of the resource `container_engine`, and the adapter of
the authorization makes every account with such a grant a member of the group. A grant of `use`
has no realization, since the socket offers nothing less than its administration, and a grant
with a condition cannot be enforced through a static group; the authorization refuses both.
`administer` is an escalation, so every grant of it states the acknowledgement
`machine_authority`; the adapter retains no acknowledgement of its own beside the grants.

```nix
flavors.desktop = {
  virtualization.containers.docker = {
    adapter = "docker";
    authority = "machine";
  };
  security.authorization.accounts.alice.grants = [
    (permission.grant permission.resources.container_engine [ "administer" ] {
      acknowledgement = permission.acknowledgement.machine_authority;
    })
  ];
};
```

An engine of the accounts hands nothing of the machine to anyone and needs no acknowledgement.

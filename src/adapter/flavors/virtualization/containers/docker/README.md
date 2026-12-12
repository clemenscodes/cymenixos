# Docker

The adapter `docker` of the port `flavors.(flavor).virtualization.containers.(engine)`, with the
docker of its `package`, that of nixpkgs by default, whose programs the hierarchy offers.

With the authority of the account, the services of every account start `dockerd-rootless` at its
first login, which runs the containers of the account in its user namespaces and finds the
privileged `newuidmap` and `newgidmap` below `/usr/bin`. The client of an account reaches its
daemon once `DOCKER_HOST` names `unix://$XDG_RUNTIME_DIR/docker.sock`.

With the authority of the machine, `dockerd` runs as the service `docker` of the init with the
file `/etc/docker/daemon.json`, the text of `foreign_code/daemon.json` with the settings: its socket
is `/run/docker.sock`, owned by the group `docker`, which the adapter adds to the machine, and its
containers log to files below `/var/lib/docker`, the directory of its state with the mode 0710.
Where its `restoration` is an `activation` instead of an `omission`, its default, the containers
keep running while the daemon restarts, so a switch leaves them alone. Where the engine states
a subnet in its `network`, the bridge `docker0` takes its gateway and its prefix as its address, and
a second subnet or a subnet of IPv6 is an error, since `docker0` takes a single address of IPv4. The daemon finds `modprobe` of kmod for the modules of its networks, and the
adapter hands the bridge `docker0` to the firewall, which forwards the traffic of the containers and
admits their requests for addresses and names on it.

Where the engine of the machine prunes, the task scheduler receives the task
`container_pruning_<engine>`, which runs `docker system prune --force` with the flags of the
`pruning` of the port, at its time.

## The escalation

The socket of docker knows no lesser access: every member of the group `docker` administers the
engine and so acts with the authority of the machine. Who is a member is never fixed here: the
adapter contributes to `flavors.(flavor).security.authorization` the realization that the group
`docker` realizes the action `administer` of the resource `container_engine`, and the adapter of
the authorization makes every account with such a grant a member of the group. A grant of `use`
has no realization, since the socket offers nothing less than its administration, and a grant
with a condition cannot be enforced through a static group; the authorization refuses both.
`administer` is an escalation, so every grant of it states the acknowledgement
`machine_authority`; the adapter keeps no acknowledgement of its own beside the grants.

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

# Containers

The port `flavors.(flavor).virtualization.containers.(engine)`, an `Option`: the engines of
containers of a flavor, any number of them, each an entry with its adapter, such as an engine
`docker` with the adapter `docker` beside an engine `podman` with the adapter `podman`. An engine
runs containers from images, each in namespaces of its own on the kernel of the machine, and pulls
the images from registries. It needs the namespaces and the control groups of the kernel, a
network for its containers and a directory for its images.

The setting `authority` of an engine states whose authority its containers run with.

| Authority | What it means |
|---|---|
| `account` | the default: every account runs the engine with its own authority, and its containers reach nothing the account cannot reach |
| `machine` | one service of the machine runs the containers with the authority of the machine; its endpoint is the resource `container_engine` of `src/core/permission`, whose action `administer`, an escalation, runs and removes the containers of the machine |

Whoever administers the engine of the machine can start a container with every directory and
every device of the machine, so the action `administer` equals the authority of the machine, and
an adapter that hands its endpoint to the accounts of a group requires the acknowledgement of the
operator.

The setting `pruning` of an engine is none, as by default, or the time of day, its `hour` and
its `minute`, three in the morning unless it states another, at which the engine removes every
container that has stopped, every network no container uses and the images of its `images`, through
a task of `flavors.(flavor).services.task_scheduler`: `dangling` by default, every image without a
name that no container needs, or `all`, every image no container needs. An hour beyond 23 and a
minute beyond 59 are refused. Its `volumes` are a `retention` by default, or a `removal` of every
volume no container uses. Where it states an `age`, a `duration`, the engine removes only what is
older than that age in whole seconds; no engine applies an age to volumes, so an age beside a
`removal` is refused. Only an engine of the machine prunes, so a pruning of an engine of the
accounts is an error. Replacing the adapter of an engine, or changing a setting, costs an
activation.

The port also builds the task of pruning of an engine, `pruning_task`, from the program of the
engine, its name and its pruning, so every adapter of an engine hands the scheduler the same task.

The setting `network` of an engine states the `subnets` of its default network, none by default,
so the engine keeps its own: each an `address` of the subnet with its prefix and the `gateway` of
the engine on it. Only an engine of the machine owns a network of the machine, so subnets of an
engine of the accounts are an error.

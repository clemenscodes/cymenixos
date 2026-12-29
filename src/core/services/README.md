# Services

The structures of the services that several ports share. A `service` is a name, an invocation,
its `log`, the location where it logs, which states the `name` of its log in the logging of its
flavor, its `dependencies`, its `awaited_ports`, its `paths` and its `readiness`. Its `paths`, and those of a
`task`, are the paths of data it needs beside those its arguments name: where the disk of such a
path is absent, the service or the task does not start and prints why. A service that states no log
retains none. Every
dependency is a port by its value, of the type `port`, such as the port
`flavors.(flavor).services.message_bus`, never its key, and the service starts only once every
service that the node of that port offers is ready, so a service names the concept it needs
and never the adapter that realizes it. Its `awaited_ports` are ports as well, whose services are
ready before it starts where the flavor has a node of such a port, and none is needed: a service that works
without a port, but uses it once it runs, names it there, such as a daemon that asks the
authorization while it starts. The `readiness`, a `service_readiness`, states when a
service is ready by its `variant`: `execution`, the default, once it runs, `notification`, once it
reports so over a file descriptor, `probe`, once its `probe`, an invocation, succeeds, or
`bus_name`, once its daemon owns its `bus_name`, a name on the message bus of the system, such as
`org.freedesktop.login1`. The variant `probe` requires its `probe`, the variant `bus_name` requires
its `bus_name`, and every other variant states neither, each a `variant_field_absence` or a
`variant_field_excess` at that field. The adapter of the init realizes them, and a readiness it
cannot realize is an error of that adapter. A service never probes a name of the bus itself: the
message bus hands the init the probe of a bus name, so the knowledge of the bus stays in its
adapter. Every structure of `work` is what one port receives.

`service` yields a service from its name and its program, invoked without arguments.

- `work.system` is what the init of a flavor, `flavors.(flavor).startup.init`, receives: its
  `services`, its `phases`, `phases.start`, the invocations that run once while the system
  starts, and `phases.shutdown`, those that run while it shuts down, each in the order of its
  list, and
  its `probes`, of which `probes.bus_name`, none by default, is the invocation that succeeds once
  the name its last argument states has an owner on the message bus of the system.
- `work.account` is what the services of the accounts, `flavors.(flavor).session.account_services`,
  receive: the `services` of every account, `services.login`, which start at its first login, and
  `services.graphical_session`, which start only once its graphical session runs.
- `work.device` is what the device manager, `flavors.(flavor).hardware.devices`, receives: the
  `rules` of its devices, a `device_rules`, `rules.files`, the files of the rules, and
  `rules.derivations`, the derivations whose rules it joins, and the `access` to the devices of a
  resource kind, a `device_access`, such as `graphics`, that the authorization grants: its
  `kind_name` and the `accounts` that reach them at all times. How a platform hands the devices to
  the active local session, and the messages of a bus of a platform, are structures of that
  platform.

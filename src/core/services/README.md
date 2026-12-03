# Services

The structures of the services that several ports share. A `service` is a name, an invocation,
its `log`, the place where it logs, which states the `name` of its log in the logging of its
flavor, its `dependencies` and its `readiness`. A service that states no log keeps none. Every
dependency is a port by its value, of the type `port`, such as the port
`flavors.(flavor).services.message_bus`, never its key, and the service starts only once every
service that the node of that port contributes is ready, so a service names the concept it needs
and never the adapter that realizes it. The `readiness`, a `service_readiness`, states when a
service is ready by its `variant`: `execution`, the default, once it runs, `notification`, once it
reports so over a file descriptor, or `probe`, once its `probe`, an invocation, succeeds. The
variant `probe` requires its `probe` and every other variant states none, each a
`variant_field_absence` or a `variant_field_excess` at the field `probe`. The adapter of the init
realizes them, and a readiness it cannot realize is an error of that adapter. Every structure of `work` is what one port receives.

`service` yields a service from its name and its program, invoked without arguments.

- `work.system` is what the init of a flavor, `flavors.(flavor).startup.init`, receives: its
  `services` and the `start_steps` that run once while the system starts.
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

# Services

The structures of the services that several ports share. A `service` is a name, an invocation
and its `log`, the place where it logs, which states the `name` of its log in the logging of its
flavor. A service that states no log keeps none. Every structure of `work` is what one port
receives.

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

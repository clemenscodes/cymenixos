# Services

The services of a machine. The port `services.service_manager` receives the work of the system,
its `services` and the `start_steps` that run once while the system starts, and offers the
program that becomes the first process. `services.terminal_login` offers a login on every
terminal it names, `services.device_manager` keeps the devices of the machine, and `services.program_service` is a
service of its own, a plan of `steps` with its `handoff` and its `rescue`, for every program a machine runs beside
the services of its adapters. The extension
adds `services`, an option.

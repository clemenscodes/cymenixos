# Services

The services of a machine. The port `services.service_manager` receives the work of the system,
its `services` and the `start_steps` that run once while the system starts, and offers the
program that becomes the first process. `services.terminal_login` offers a login on every
terminal it names, and `services.device_manager` keeps the devices of the machine. The extension
adds `services`, an option.

# Services

The services on Linux, extending `src/core/services`.

- `device_work` is what the device manager, `flavors.(flavor).hardware.devices`, receives: the
  `rules` of the core and the `access` to the devices of a resource kind, each a `device_access`,
  which adds to the access of the core the `session_marker`, the tag of a rule of the device
  manager through which the login of the flavor hands the devices to the active local session,
  where a grant binds them to presence.
- `bus_work` is what the bus of the system, `flavors.(flavor).services.message_bus`, receives: its
  `providers`, the packages whose policies and services it reads, and the `access` that the
  authorization grants, each a `bus_access`: the `accounts` that may send the `messages` it names,
  each a `message` of the bus with its `destination`, the name of the service that receives it,
  such as `org.bluez`, and its `interface` and its `member`, every interface and every member of
  the destination where it names none.

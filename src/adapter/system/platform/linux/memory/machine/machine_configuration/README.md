# Machine configuration

The configuration of the system in memory for one machine: the files of the memory machine,
resolved through `configuration`, with the values only the machine knows laid over them. The
machine states its `processor`, the adapter of its microcode such as `intel`, or `null`, the
`terminals` of its console, the `authorized_keys` that dropbear admits for root, its
`network_interfaces` with their wake, its `host_name`, which the system in memory takes and
announces through avahi in the `discovery_domain`, `local` by default, as the installed machine
does, or `null`, which retains `cymenixos-memory`, and an `extension` of ports of the flavor, such as the guest
drivers of a virtual machine. The service `status` runs the part `status` on those terminals with
the host key of dropbear. The part selects no adapter: every adapter is stated in the files.

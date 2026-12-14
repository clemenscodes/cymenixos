# Virtualization

What a flavor runs beside itself, or inside a host, through virtualization.

- `hardware`: the hardware a hypervisor offers when the flavor itself is a guest, such
  as the virtual devices of an emulator, a list of adapters, each an emulator.
- `hypervisor`: the hypervisors that run virtual machines, the guests, on the
  flavor, a list of adapters.
- `containers.(engine)`: the engines that run containers, each an entry with its adapter, so a
  flavor runs two engines side by side.
- `android`: Android in a container that shares the kernel of the flavor, whose apps
  appear in the graphical session of an account, a list of adapters, each a runtime.

Each of them is an `Option`. A hypervisor and an engine of containers run with one of two
authorities, `account` by default or `machine`. With the authority of the account, every account
runs its own guests or containers with its own authority, and the flavor hands nothing of the
machine to anyone. With the authority of the machine, one service of the machine runs them, and its
endpoint is the resource `hypervisor` or `container_engine` of `src/core/permission`, of the kind
`service_endpoint`. Its action `administer` is an escalation: whoever administers the guests or
the containers of the machine can give them every disk and every device of the machine, so the
action equals the authority of the machine. Which accounts reach the endpoint is never a fixed
group: the grants of `flavors.(flavor).security.authorization` on the resource alone decide it,
each with the acknowledgement `machine_authority`, as the section "Permissions" of
`docs/ARCHITECTURE.md` demands. The adapter of an endpoint of the machine also requires that
acknowledgement in its own settings, the consent of the operator to run such an endpoint at all.

# Hypervisor

The port `flavors.(flavor).virtualization.hypervisor`, an `Option`: the hypervisors of a flavor,
a list of adapters its node selects, side by side. A hypervisor runs virtual machines, its guests,
each with a kernel of its own on the processor of the machine. It needs the virtualization of the
processor, which the kernel offers, and it offers its guests emulated hardware and an endpoint
through which a principal manages them.

Its setting `authority` states whose authority the guests run with.

| Authority | What it means |
|---|---|
| `account` | the default: every account runs its own hypervisor, which starts once the account connects to it, and its guests run with the authority of that account; nothing of the machine is reached |
| `machine` | one service of the machine runs every guest; its endpoint is the resource `hypervisor` of `src/core/permission`, whose action `use` observes the guests and whose action `administer`, an escalation, defines, starts and stops them |

Its setting `guests` states what the hypervisor offers its guests, each offer `presence`, as by
default, or `absence`.

| Offer | What a guest receives |
|---|---|
| `trusted_platform_module` | an emulated trusted platform module, which an operating system such as Windows 11 requires |
| `directory_sharing` | directories of the machine, shared into the guest as a file system |
| `device_redirection` | the devices on the universal serial bus of the session of an account, handed to a guest while the account is present at its seat |

Every hypervisor receives the `hooks` of the adapters of other ports, each a program that runs
when a guest starts or stops, such as the lighting, which pauses while a guest uses the graphics
card its controller reaches. A hook states its `name`; its `devices`, the bus addresses of the
devices of the machine it watches, such as `0000:03:00.0`; its `start`, the invocation that runs
before a guest takes the devices of the machine; and its `stop`, the invocation that runs once a
guest has released them. Each invocation is none by default, and receives the name of the guest
as its last argument. A hook that names devices runs only for a guest that takes one of them, and
a hook that names none runs for every guest. A device beside a bus address and an argument that
is a parameter of the kernel are refused.

Its setting `networks` names the virtual networks of the hypervisor, each by its name with the
`bridge` of the machine it creates, the `gateway`, the `address` of the machine on the network and
its `prefix`, the `leases`, the `first` and the `last` address it hands its guests, none where it
states none, and its `start`, `automation` by default or `manual_control`. By default it names the
network `default` of libvirt: the bridge `virbr0`, the gateway `192.168.122.1/24` and the leases
from `192.168.122.2` to `192.168.122.254`, started with the hypervisor. A declared map replaces it.
Only the hypervisor of the machine creates them, since the hypervisor of an account reaches no
bridge of the machine.

Replacing the adapter, or changing a setting, costs an activation.

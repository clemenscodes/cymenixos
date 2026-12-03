# Message bus

The port `flavors.(flavor).services.message_bus`: the bus of the system. It receives its
`providers`, the packages whose policies and services the bus reads, and the `access` the
authorization grants, the accounts that may send the messages it names. It loses no contribution:
a policy, a service or an access that reaches a flavor without a bus is a delivery absence that
names its contributor, so every program that needs the bus of the system requires one through what
it contributes to it.

Its interface states the `activation`, the invocation that hands every variable of the session it
runs in to the activation of the session bus, so a desktop hands its display to the bus through the
port and never through the package of its adapter.

# Adapter

An adapter implements a port and lives in the directory directly beneath it. It has settings of its
own, apart from those of its port, which a configuration states under its name in `adapters` of a
node, adds its own dependencies to those of its port, among them `type.realizations` of the
channels it reads, and has an `implementation`. The implementation receives the settings of its
node, its own settings, the settings of the collection of its port, the names of the entries on the
path of its node, the interfaces of its dependencies and the realizations it reads, the manifest of
its assembly and `context`, the values the caller of the assembly hands over, and yields its
interface and its errors, nothing else. A dependency the adapter states that its port states
already is an error of its declaration. An adapter is never a value inside a setting.

An adapter states `kernel_interfaces`, the interfaces of the system it supports, empty by default
for an adapter whose program does not depend on the kernel, and `realizations`, the channels of
the interface of its system it offers in `interface.realization`, none by default. It may state
`required_realizations`, the channels among them whose values a reader must take, none by default,
so a value it offers there that no selected adapter reads is an error.

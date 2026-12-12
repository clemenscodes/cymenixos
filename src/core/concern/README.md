# Concern

A concern spans every program of a user, such as the appearance, and is defined once; a role
whose program differs states an exception of it, never an adapter. `concern` takes the `port` of
the concern that a role reads, such as `flavors.(flavor).appearance.fonts.monospace`, its
`interface`, the `exception` of that role for it, such as the `fonts.monospace` of its setting
`appearance`, and the `path` of the exception in the node of the role, and yields the bound
concern, its `value` and its `errors`.

The `value` is the interface with every field the exception states laid over it: where both state
a set of keys, it descends into it, so a stated `size` replaces the size and keeps the family, and
a field the exception leaves out, `null`, keeps the value of the concern. A concern the role does
not receive, `null`, stays `null`. It walks with `builtins.genericClosure` and reads the result of
every set from a table, so no function recurses.

An exception that states its `presence` as `absence` declines the concern: the `value` is `null`
whatever the interface, as if the role received no concern, so a role keeps the native look of its
program while the flavor states a theme. A `presence` of `presence`, or none, binds the concern,
and the `presence` itself is never laid over the interface.

The `errors` contain a `concern_absence` where the role states an exception that sets at least one
field while the flavor states no node of the concern, with the path of the exception and the key
of the port, so an exception is never lost in silence.

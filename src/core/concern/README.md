# Concern

A concern spans every program of a user, such as the appearance, and is defined once; a role
whose program differs states an exception of it, never an adapter. `binding` takes the
`interface` of the port of a concern that a role reads, such as the font of `monospace`, and the
`exception` of that role for it, such as the `fonts.monospace` of its setting `appearance`, and
yields the interface with every field the exception states laid over it: where both state a set
of keys, it descends into it, so a stated `size` replaces the size and keeps the family, and a
field the exception leaves out, `null`, keeps the value of the concern. A concern the role does
not receive, `null`, stays `null`. It walks with `builtins.genericClosure` and reads the result of
every set from a table, so no function recurses.

`errors` takes the same `interface` and `exception`, the `path` of the exception in the node of
the role and the `key` of the port of the concern, and yields a `concern_absence` where the role
states an exception that sets at least one field while the flavor states no node of the concern,
so an exception is never lost in silence.

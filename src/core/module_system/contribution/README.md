# Contribution

A contribution is a value an adapter returns for another port, its receiver, such as a service
for the service manager. The assembly checks it against the reception of its receiver and hands
it to the adapter of that port filled with the defaults of that reception.

`contribution` is called with the receiver and the value. `contribution.addressed_contribution`
takes the receiver, its `address`, the names of the entries it reaches, such as
`{ flavor = "desktop"; }`, and the value, so a contribution of `system` reaches the receiver of one
flavor alone, where a plain contribution reaches the receiver of every flavor. `contribution.values` takes the path
of a field of a list, such as `[ "steps" "root" ]`, and contributions, such as those an
implementation receives or those an instance returns to several receivers, and yields the values
of that field over all of them, one list after the other in the order of the contributions, where
a contribution without the field, or with an option along the path that is none, adds none.

Where a placeholder repeats along a path below a recursion, the name an address states for it is
matched against the innermost name of that placeholder, and a list of names, such as
`{ volume = [ "vault" "root" ]; }`, against every name of that placeholder along the path, from
the outside in.

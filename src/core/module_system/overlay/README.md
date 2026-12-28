# Overlay

An overlay puts a value over a base, key by key: where both state a set of keys, it descends into
it and retains every key of the base the value leaves out; everywhere else the value wins whole, so
a list, a text or a derivation of the value replaces that of the base. `overlay` takes the `base`
and the `value` and yields the result, which the check of a configuration uses to bind the entry of
a user with the value of a flavor. It walks with `builtins.genericClosure` and reads the result of
every set from a table, so no function recurses.

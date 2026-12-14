# Selection

What an adapter reads from a port of a list of adapters it depends on, which it receives as a map
from the name of every selected adapter to its interface. `default_interface` takes that map and
yields the interface that states itself the default in its field `default_selection`, the adapter the setting of the port names,
such as `default_editor`; an interface without the field `default_selection` is never the default. Where the port selects one adapter alone and names no default, that
adapter is the default, and where it selects several without a default or none at all, the result
is `null`.

`designated_interface` does the same for a port whose interface names its default by a field of
its own, such as `default_selector` of the selection of a shell: it takes the name of that field
and the map, and `default_interface` is `designated_interface` with the field `default_selection`.

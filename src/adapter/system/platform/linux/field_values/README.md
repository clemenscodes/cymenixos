# Field values

The values of one field of every value a reader receives from a channel. `field_values` takes the
path of a field, such as `[ "session" "services" ]`, and the values of a channel, each the `value`
of an offer, and joins the lists at that path in order, so a value that states no such field adds
nothing. Every adapter that reads a channel of the interface `linux` reads its values through it.

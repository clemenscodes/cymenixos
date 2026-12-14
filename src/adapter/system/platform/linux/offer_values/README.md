# Offer values

The values a reader receives from a channel. `offer_values` takes the offers of a channel, each a
record of the `path` and the `entry_names` of its provider and its `value`, and yields their
values in the order of the assembly, so every adapter that reads a channel of the interface `linux`
and needs no provider takes its values through it instead of a map of its own.

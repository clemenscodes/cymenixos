# Graphics

The port `flavors.(flavor).hardware.graphics.(device)`: the drivers of the graphics of a flavor.
Every entry is one kind of graphics device with its adapter, such as the drivers of mesa for an
integrated graphics beside those of another vendor for a second card, and every program of the
flavor finds the drivers of every entry.

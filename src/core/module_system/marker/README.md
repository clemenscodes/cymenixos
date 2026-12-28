# Marker

A marker is a name a port states among its `markers`, as a trait of Carte names its supertraits.
The module system knows no marker of its own; a domain declares its markers, and its rules read
them from the ports of its locations. `name` yields the name of a marker, and `names` the names of
the markers of a port in their order.

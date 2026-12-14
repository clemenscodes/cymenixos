# The cases of ftdi

Every case implements the adapter `ftdi` through the tree of the platform and reads its
realization in the channel `devices`: the kind `bus_bridge` with the match of each of the three
bridges of FTDI by vendor and product.

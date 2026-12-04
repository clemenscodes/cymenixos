# UDP socket

The adapter `udp_socket` of the port `WakeSender` of the family `transition`: it sends a packet of
the wake as one datagram of UDP from a socket of its own, with broadcasts allowed, to the target it
receives, such as the broadcast address of the network at port 9, where the card of a sleeping
machine listens for its magic packet.

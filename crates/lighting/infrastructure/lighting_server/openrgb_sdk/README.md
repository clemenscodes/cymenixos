# lighting_infrastructure_lighting_server_openrgb_sdk

The adapter of the ports `lighting_server` and `lighting_connection` that uses the network
protocol of the SDK server of OpenRGB, version 4 at most, over TCP. It agrees on the version with
the server, which an older server that does not respond within a second makes version 0, names
itself `cymenixos`, reads the data of every controller, and sends the updates of a mode,
of the colors of the lights and of the size of a zone. An update of a mode starts from the mode as
the server reported it, so every value the controller configuration leaves alone reaches the server unchanged. A
controller whose serial starts with `wireless:`, such as the wireless fans of Lian Li, takes its
new look through another mode first.

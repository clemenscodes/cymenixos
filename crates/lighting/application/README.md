# lighting_application

The use cases of the lighting: switch the lighting on, switch it off, toggle it, adjust its
brightness and read its state. Every use case reads the configuration and the state through their
ports, and realizes the configuration of every controller of every server through the port
`lighting_server`. It refreshes the controllers after the configurations, and realizes the configurations of the
controllers whose check fails again, three times at most, with a new connection each time. A
controller that never passes its check, or a server that never responds, is an omission of the
outcome. The configuration, the state, the looks and the controllers that cross a port are types
of the application, which it translates into those of `lighting_core_lighting`, so no adapter names
the core. The state the use case reaches is written through the port `state_store`, whatever the
servers did.

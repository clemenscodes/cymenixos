# transition_infrastructure_storage_closure_supply_socket

The adapter of the port `closure_supply` that a deployment uses: it connects to the unix socket the
session of `cymenixos deploy` forwards into the system in memory, writes every path the store of the
root lacks on a line and an empty line, and extracts the archive of `tar` the deployment answers
below the root, so the paths travel from the client straight onto the disk and never through the
memory of the machine. An error names the socket or the invocation of `tar` and its cause.

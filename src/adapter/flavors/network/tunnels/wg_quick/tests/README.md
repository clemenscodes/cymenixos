# The cases of wg_quick

Every case fills or checks a value against the settings of the adapter, its routing table, or calls
its implementation with a node of one tunnel with a route and a peer, and compares the channels
of its realization, the service and the configuration file of its realizations with their
expectation. The adapter is loaded with a `writeText` whose file is its own text, so further cases
read the lines `MTU`, `ListenPort`, `FwMark`, `DNS` and `PersistentKeepalive` of the configuration without building it,
the opening of the port to listen on, and the error of name servers without a resolution of names.

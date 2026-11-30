# Discovery

The port `flavors.(flavor).network.names.discovery`, an `Option`: the discovery of names and
services on the local network. The flavor always publishes its host name. Its setting
`publications` names what it publishes beyond it, among `addresses`, the addresses of the machine,
and `account_services`, the services its accounts announce; it publishes neither unless it names
them.

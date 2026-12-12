# Discovery

The port `flavors.(flavor).network.names.discovery`, an `Option`: the discovery of names and
services on the local network. The flavor always publishes its host name. Its setting
`publications` names what it publishes beyond it, among `addresses`, the addresses of the machine,
`account_services`, the services its accounts announce, `domain`, the domain it browses,
`hardware_information`, its processor and its system, and `workstation`, a service that names the
machine as a workstation; it publishes none of them unless it names them.

Its setting `reflection` is false by default, and where it is true the flavor repeats the
announcements of one network on every other it reaches. Its setting `domains` states the `name` of
its domain, `local` by default, and the domains it is `browsing` beyond it, none by default. Its
setting `protocols` names the versions of the internet protocol it serves, both by default, and its
setting `interfaces` the interfaces it serves alone, none by default, which serves every interface.

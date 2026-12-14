# Nftables

The adapter `nftables` of the port `flavors.(flavor).network.protection.firewall`: one table
`inet firewall` that every activation replaces as a whole, so that the tables of other programs,
such as the one of a virtual private network, stay as they are. Input drops by default and logs
nothing. It accepts the loopback interface and every trusted interface of the port, echo replies
of ICMPv6 before connection tracking, replies to connections the machine started, the ports and
ranges every opening of the settings and of the offers in the channel `firewall` names, on every
interface or on the interface an opening names alone, through `iifname`, and from the sources it names alone, through
`ip saddr` and `ip6 saddr`, echo requests unless `echo_request` is `false`, every message of
ICMPv6 except redirects and node information queries, and DHCPv6 for the client. Where
`input.policy` is `rejection`, a packet no rule admits receives a reset of TCP or a refusal of
ICMP.

The chain `reverse_path` drops a packet whose source address no route reaches, and weighs the
mark of the packet as a virtual private network sets it: with `strictness`, the route must leave
through the interface the packet arrived on, with `looseness` any route counts, and with
`null` the chain is left out. Where `forwarding.policy` is `drop` or `rejection`, the chain
`forward` accepts the replies of known connections and the input of every trusted interface and
of every bridge it receives, and drops or refuses the rest; with `acceptance` no such chain exists.

The ruleset is `/etc/nftables.conf`, the text of `foreign_code/nftables.conf` with the rules of
the settings in place of its words between `@`, and the transition loads it with `nft`. The rules
of the openings share one rule for every interface and every set of sources, with the ports in the
order of their numbers.

Where `connection_tracking.strictness` is `false`, retransmitted packets on a lossy link are not dropped
as invalid. The adapter offers the module `ip_tables` in the channel `drivers` of the interface
`linux` as a module the kernel never loads by its alias, so no rule of iptables runs beside those of nftables.

Every bridge it receives opens, on that interface alone, UDP port 67 for the addresses and port 53
of UDP and TCP for the names that the guests behind the bridge request, once however many adapters
name the bridge. The tracking of connections is a tunable of the kernel,
`net.netfilter.nf_conntrack_tcp_be_liberal`, which the adapter offers in that channel as `1` with
`tolerance` and as `0` with `strictness`, so a change back to strictness resets it.

It reads the values the selected adapters offer in the channel `firewall` of the interface
`linux`. Its program, its ruleset and the invocation that loads it in the phase
`transition` are its realization in the channel `root`.

It offers the probe `firewall` in the channel `probes`, which expects the table `inet firewall` to exist.

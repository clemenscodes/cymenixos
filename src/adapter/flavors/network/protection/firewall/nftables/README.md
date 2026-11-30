# Nftables

The adapter `nftables` of the port `flavors.(flavor).network.protection.firewall`: one table
`inet firewall` that every activation replaces as a whole, so that the tables of other programs,
such as the one of a virtual private network, stay as they are. Input drops by default and logs nothing. It accepts the loopback interface,
echo replies of ICMPv6 before connection tracking, replies to connections the machine started,
the ports every opening of the settings and of the contributions names, on every interface or on
the interface an opening names alone, through `iifname`, echo requests, every
message of ICMPv6 except redirects and node information queries, and DHCPv6 for the client. The
chain `reverse_path` drops a packet whose source address no route reaches, in the loose
mode, and weighs the mark of the packet as a virtual private network sets it. The ruleset is
`/etc/nftables.conf`, the text of `foreign_code/nftables.conf` with the rules of the openings
of TCP and UDP in place of `@tcp_rule@` and `@udp_rule@` and the rules of the openings bound to an
interface in place of `@interface_rules@`, and the transition loads it with
`nft`.

Where `connection_tracking` is `tolerance`, retransmitted packets on a lossy link are not dropped
as invalid. The kernel of the flavor receives the module `ip_tables` as a module it never loads
by its alias, so no rule of iptables runs beside those of nftables.

Every bridge it receives opens, on that interface alone, UDP port 67 for the addresses and port 53
of UDP and TCP for the names that the guests behind the bridge request, once however many adapters
name the bridge. The tracking of connections is a tunable of the kernel,
`net.netfilter.nf_conntrack_tcp_be_liberal`, which the adapter hands the kernel as `1` with
`tolerance` and as `0` with `strictness`, so a change back to strictness resets it.

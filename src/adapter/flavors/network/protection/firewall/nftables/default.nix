{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    concatMap
    concatStringsSep
    filter
    lessThan
    readFile
    replaceStrings
    sort
    ;
  inherit (packages)
    lib
    nftables
    writeText
    ;
  inherit (lib) unique;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  ruleset_template = readFile ./foreign_code/nftables.conf;
  protocol_names = {
    transmission_control_protocol = "tcp";
    user_datagram_protocol = "udp";
  };
  opening_port = opening: opening.port;
  opening_interface = opening: opening.interface or null;
  global_opening = opening: opening_interface opening == null;
  bound_opening = opening: !(global_opening opening);
  protocol_rule =
    selector: protocol: openings:
    let
      protocol_presence = opening: opening.protocol == protocol;
      protocol_openings = filter protocol_presence openings;
      protocol_ports = unique (map opening_port protocol_openings);
      destination_ports = sort lessThan protocol_ports;
      port_list = concatStringsSep ", " (map toString destination_ports);
    in
    if destination_ports == [ ] then
      ""
    else
      "${selector}${protocol_names.${protocol}} dport { ${port_list} } accept";
  interface_rules =
    openings: interface:
    let
      interface_match = opening: opening_interface opening == interface;
      interface_openings = filter interface_match openings;
      selector = "iifname \"${interface}\" ";
      rule = protocol: protocol_rule selector protocol interface_openings;
      rules = map rule [
        "transmission_control_protocol"
        "user_datagram_protocol"
      ];
      rule_presence = text: text != "";
    in
    filter rule_presence rules;
  load_invocation = process.invocation "${nftables}/bin/nft" [
    "--file"
    "/etc/nftables.conf"
  ];
  load_step = process.step "firewall_ruleset" load_invocation {
    predecessors = [ "activation" ];
  };
  tracking_values = {
    strictness = "0";
    tolerance = "1";
  };
  bridge_openings =
    interface:
    map (protocol_port: protocol_port // { inherit interface; }) [
      {
        protocol = "user_datagram_protocol";
        port = 67;
      }
      {
        protocol = "user_datagram_protocol";
        port = 53;
      }
      {
        protocol = "transmission_control_protocol";
        port = 53;
      }
    ];
in
adapter {
  port = ports.flavors.network.protection.firewall;
  name = "nftables";
  receivers = [
    ports.flavors.base.hierarchy
    ports.flavors.startup.kernel
  ];
  implementation =
    {
      node,
      contributions,
      ...
    }:
    let
      contributed_openings = contribution.values [ "openings" ] contributions;
      bridges = unique (contribution.values [ "bridges" ] contributions);
      openings =
        node.openings ++ contributed_openings ++ concatMap bridge_openings bridges;
      global_openings = filter global_opening openings;
      bound_openings = filter bound_opening openings;
      transmission_control_rule =
        protocol_rule "" "transmission_control_protocol"
          global_openings;
      user_datagram_rule = protocol_rule "" "user_datagram_protocol" global_openings;
      interfaces = unique (map opening_interface bound_openings);
      bound_rules = concatMap (interface_rules bound_openings) interfaces;
      interface_text = concatStringsSep "\n    " bound_rules;
      placeholders = [
        "@tcp_rule@"
        "@udp_rule@"
        "@interface_rules@"
      ];
      rule_texts = [
        transmission_control_rule
        user_datagram_rule
        interface_text
      ];
      ruleset_text = replaceStrings placeholders rule_texts ruleset_template;
      ruleset = writeText "nftables.conf" ruleset_text;
      tracking_value = tracking_values.${node.connection_tracking};
    in
    {
      contributions = [
        (contribution ports.flavors.startup.kernel {
          blacklisted_modules = [ "ip_tables" ];
          tunables."net.netfilter.nf_conntrack_tcp_be_liberal" = tracking_value;
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ nftables ];
          configuration_files = [
            {
              path = "/etc/nftables.conf";
              source = "${ruleset}";
            }
          ];
          steps.transition = [ load_step ];
        })
      ];
    };
}

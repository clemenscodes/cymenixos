{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (builtins)
    concatMap
    concatStringsSep
    filter
    lessThan
    match
    readFile
    replaceStrings
    sort
    ;
  inherit (cymenixos)
    adapter
    ports
    process
    type
    ;
  inherit (cymenixos.packages)
    lib
    nftables
    writeText
    ;
  inherit (lib) optional unique;
  ruleset_template = readFile ./foreign_code/nftables.conf;
  rule_separator = "\n    ";
  protocol_names = {
    transmission_control_protocol = "tcp";
    user_datagram_protocol = "udp";
  };
  opening_range = opening: opening.range or null;
  opening_start =
    opening:
    let
      range = opening_range opening;
    in
    if range == null then opening.port else range.start;
  opening_element =
    opening:
    let
      range = opening_range opening;
    in
    if range == null then
      toString opening.port
    else
      "${toString range.start}-${toString range.end}";
  opening_interface = opening: opening.interface or null;
  opening_sources = opening: sort lessThan (unique (opening.sources or [ ]));
  opening_group = opening: {
    interface = opening_interface opening;
    sources = opening_sources opening;
  };
  global_group = {
    interface = null;
    sources = [ ];
  };
  version_6_presence = source: match ".*:.*" source != null;
  version_4_presence = source: !(version_6_presence source);
  start_order = left: right: opening_start left < opening_start right;
  text_presence = text: text != "";
  protocol_rule =
    selector: protocol: openings:
    let
      protocol_presence = opening: opening.protocol == protocol;
      protocol_openings = sort start_order (filter protocol_presence openings);
      elements = unique (map opening_element protocol_openings);
      element_list = concatStringsSep ", " elements;
      protocol_name = protocol_names.${protocol};
    in
    if elements == [ ] then
      ""
    else
      "${selector}${protocol_name} dport { ${element_list} } accept";
  source_selectors =
    sources:
    let
      version_4_sources = filter version_4_presence sources;
      version_6_sources = filter version_6_presence sources;
      selector =
        family: family_sources:
        "${family} saddr { ${concatStringsSep ", " family_sources} } ";
      version_4_selectors = optional (version_4_sources != [ ]) (
        selector "ip" version_4_sources
      );
      version_6_selectors = optional (version_6_sources != [ ]) (
        selector "ip6" version_6_sources
      );
    in
    if sources == [ ] then [ "" ] else version_4_selectors ++ version_6_selectors;
  group_rules =
    openings: group:
    let
      group_presence = opening: opening_group opening == group;
      group_openings = filter group_presence openings;
      interface_selector =
        if group.interface == null then "" else "iifname \"${group.interface}\" ";
      selectors = map (source_selector: interface_selector + source_selector) (
        source_selectors group.sources
      );
      selector_rules =
        selector:
        map (protocol: protocol_rule selector protocol group_openings) [
          "transmission_control_protocol"
          "user_datagram_protocol"
        ];
    in
    filter text_presence (concatMap selector_rules selectors);
  interface_rule = interface: "iifname \"${interface}\" accept";
  reverse_path_rules = {
    strictness = "fib saddr . mark . iif oif exists accept";
    looseness = "fib saddr . mark oif exists accept";
  };
  reverse_path_chain =
    filter_mode:
    if filter_mode == null then
      ""
    else
      concatStringsSep "\n" [
        "chain reverse_path {"
        "    type filter hook prerouting priority mangle + 10; policy drop;"
        "    meta nfproto ipv4 udp sport . udp dport { 67 . 68, 68 . 67 } accept"
        "    ${reverse_path_rules.${filter_mode}}"
        "  }"
      ];
  refusal_rules = [
    "meta l4proto tcp reject with tcp reset"
    "reject"
  ];
  policy_rules = {
    acceptance = [ ];
    drop = [ ];
    rejection = refusal_rules;
  };
  forward_chain =
    policy: interfaces:
    let
      interface_lines = map (interface: "    ${interface_rule interface}") interfaces;
      policy_lines = map (rule: "    ${rule}") policy_rules.${policy};
    in
    if policy == "acceptance" then
      ""
    else
      concatStringsSep "\n" (
        [
          "chain forward {"
          "    type filter hook forward priority filter; policy drop;"
          "    ct state vmap { invalid : drop, established : accept, related : accept }"
        ]
        ++ interface_lines
        ++ policy_lines
        ++ [ "  }" ]
      );
  echo_request_rule =
    acceptance: if acceptance then "icmp type echo-request accept" else "";
  icmpv6_refusal =
    acceptance:
    if acceptance then "nd-redirect, 139" else "nd-redirect, 139, echo-request";
  load_invocation = process.invocation "${nftables}/bin/nft" [
    "--file"
    "/etc/nftables.conf"
  ];
  tracking_value = strictness: if strictness then "0" else "1";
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
  kernel_interfaces = [ "linux" ];
  dependencies.realizations.firewall = type.realizations "firewall" channels.firewall;
  realizations = [
    "probes"
    "drivers"
    "root"
  ];
  required_realizations = [ "root" ];
  implementation =
    {
      node,
      dependencies,
      ...
    }:
    let
      receptions = cymenixos.linux.offer_values dependencies.realizations.firewall;
      offered_openings = field_values [ "openings" ] receptions;
      bridges = unique (field_values [ "bridges" ] receptions);
      openings =
        node.openings ++ offered_openings ++ concatMap bridge_openings bridges;
      groups = unique ([ global_group ] ++ map opening_group openings);
      opening_rules = concatMap (group_rules openings) groups;
      trusted_interfaces = unique ([ "lo" ] ++ node.interfaces.trusted_names);
      forwarded_interfaces = unique (node.interfaces.trusted_names ++ bridges);
      placeholders = [
        "@reverse_path_chain@"
        "@trusted_interface_rules@"
        "@input_refusal_rules@"
        "@opening_rules@"
        "@echo_request_rule@"
        "@icmpv6_refusals@"
        "@forward_chain@"
      ];
      rule_texts = [
        (reverse_path_chain node.reverse_path.filter)
        (concatStringsSep rule_separator (map interface_rule trusted_interfaces))
        (concatStringsSep rule_separator policy_rules.${node.input.policy})
        (concatStringsSep rule_separator opening_rules)
        (echo_request_rule node.echo_request)
        (icmpv6_refusal node.echo_request)
        (forward_chain node.forwarding.policy forwarded_interfaces)
      ];
      ruleset_text = replaceStrings placeholders rule_texts ruleset_template;
      ruleset = writeText "nftables.conf" ruleset_text;
      connection_tracking_value = tracking_value node.connection_tracking.strictness;
      firewall_probe = cymenixos.linux.probe {
        name = "firewall";
        expectation = "nftables table firewall present";
        text = "${nftables}/bin/nft list table inet firewall > /dev/null";
      };
    in
    {
      interface.realization = {
        probes = [ { probes = [ firewall_probe ]; } ];
        drivers = [
          {
            modules.refusals = [ "ip_tables" ];
            tunables."net.netfilter.nf_conntrack_tcp_be_liberal" =
              connection_tracking_value;
          }
        ];
        root = [
          {
            programs = [ nftables ];
            configuration_files = [
              {
                path = "/etc/nftables.conf";
                source = "${ruleset}";
              }
            ];
            phases.transition = [ load_invocation ];
          }
        ];
      };
    };
}

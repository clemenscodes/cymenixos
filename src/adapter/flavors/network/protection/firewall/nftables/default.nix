{ cymenixos, ... }:
let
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
    contribution
    ports
    process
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
    if range == null then opening.port else range.first;
  opening_element =
    opening:
    let
      range = opening_range opening;
    in
    if range == null then
      toString opening.port
    else
      "${toString range.first}-${toString range.last}";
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
    if filter_mode == "absence" then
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
  echo_request_rules = {
    acceptance = "icmp type echo-request accept";
    refusal = "";
  };
  icmpv6_refusals = {
    acceptance = "nd-redirect, 139";
    refusal = "nd-redirect, 139, echo-request";
  };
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
      groups = unique ([ global_group ] ++ map opening_group openings);
      opening_rules = concatMap (group_rules openings) groups;
      trusted_interfaces = unique ([ "lo" ] ++ node.interfaces.trusted);
      forwarded_interfaces = unique (node.interfaces.trusted ++ bridges);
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
        echo_request_rules.${node.echo_request}
        icmpv6_refusals.${node.echo_request}
        (forward_chain node.forwarding.policy forwarded_interfaces)
      ];
      ruleset_text = replaceStrings placeholders rule_texts ruleset_template;
      ruleset = writeText "nftables.conf" ruleset_text;
      tracking_value = tracking_values.${node.connection_tracking};
    in
    {
      contributions = [
        (contribution ports.flavors.startup.kernel {
          modules.refusals = [ "ip_tables" ];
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

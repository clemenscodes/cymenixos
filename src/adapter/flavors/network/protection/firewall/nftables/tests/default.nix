{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elem
    filter
    head
    isString
    match
    split
    ;
  inherit (cymenixos) filling;
  text_packages = cymenixos.packages // {
    writeText = _: text: text;
  };
  nftables = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  firewall = import ../../. { inherit cymenixos; };
  firewall_node =
    settings:
    filling {
      type = firewall.settings;
      value = settings;
    };
  ssh_opening = {
    protocol = "transmission_control_protocol";
    port = 22;
  };
  outcome_settings =
    settings: firewall_values:
    nftables.implementation {
      node = firewall_node settings;
      settings = { };
      dependencies.realizations.firewall = map (value: {
        path = [ "provider" ];
        entry_names = { };
        inherit value;
      }) firewall_values;
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  implementation =
    strictness:
    outcome_settings {
      connection_tracking = { inherit strictness; };
      openings = [ ssh_opening ];
    } [ ];
  strict = implementation true;
  dns_opening = {
    protocol = "user_datagram_protocol";
    port = 53;
  };
  bound_dns = dns_opening // {
    interface = "virbr0";
  };
  ruleset_text =
    settings: firewall_values:
    (head (root_work (outcome_settings settings firewall_values))
      .configuration_files).source;
  ruleset_source_offered =
    firewall_values: ruleset_text { openings = [ ssh_opening ]; } firewall_values;
  ruleset_source = openings: ruleset_source_offered [ { inherit openings; } ];
  ruleset_lines = settings: offered_lines settings [ ];
  offered_lines =
    settings: firewall_values:
    let
      lines = filter isString (split "\n" (ruleset_text settings firewall_values));
      trimmed_line = line: head (match " *(.*)" line);
    in
    filter text_presence (map trimmed_line lines);
  text_presence = text: text != "";
  line_presence = settings: line: elem line (ruleset_lines settings);
  tolerant = implementation false;
  realization_value =
    outcome: channel: head outcome.interface.realization.${channel};
  root_work = outcome: realization_value outcome "root";
  kernel_work = outcome: realization_value outcome "drivers";
  transition_invocations = outcome: (root_work outcome).phases.transition;
  invocation_program = invocation: baseNameOf invocation.program;
  argument_text = argument: argument.text;
  load_invocation = head (transition_invocations strict);
in
[
  {
    name = "a nftables offers its realization in the channels drivers, probes and root";
    outcome = attrNames strict.interface.realization;
    expectation = [
      "drivers"
      "probes"
      "root"
    ];
  }
  {
    name = "a nftables forbids the module ip_tables to the kernel";
    outcome = (kernel_work strict).modules.refusals;
    expectation = [ "ip_tables" ];
  }
  {
    name = "a nftables installs its ruleset as the file nftables.conf";
    outcome = map (file: file.path) (root_work strict).configuration_files;
    expectation = [ "/etc/nftables.conf" ];
  }
  {
    name = "a nftables loads its ruleset in the transition";
    outcome = {
      program = invocation_program load_invocation;
      arguments = map argument_text load_invocation.arguments;
    };
    expectation = {
      program = "nft";
      arguments = [
        "--file"
        "/etc/nftables.conf"
      ];
    };
  }
  {
    name = "a nftables with strictness loads its ruleset and nothing else";
    outcome = map invocation_program (transition_invocations strict);
    expectation = [ "nft" ];
  }
  {
    name = "the tracking of connections is a tunable of the kernel, reset by strictness";
    outcome = map (outcome: (kernel_work outcome).tunables) [
      strict
      tolerant
    ];
    expectation = [
      { "net.netfilter.nf_conntrack_tcp_be_liberal" = "0"; }
      { "net.netfilter.nf_conntrack_tcp_be_liberal" = "1"; }
    ];
  }
  {
    name = "a bridge opens the addresses and the names of its guests once";
    outcome =
      ruleset_source_offered [
        { bridges = [ "virbr0" ]; }
        { bridges = [ "virbr0" ]; }
      ] == ruleset_source [
        (bound_dns // { port = 67; })
        bound_dns
        (bound_dns // { protocol = "transmission_control_protocol"; })
      ];
    expectation = true;
  }
  {
    name = "an opening bound to an interface changes the ruleset";
    outcome = ruleset_source [ ] != ruleset_source [ bound_dns ];
    expectation = true;
  }
  {
    name = "a bound opening differs from an opening of every interface";
    outcome = ruleset_source [ dns_opening ] != ruleset_source [ bound_dns ];
    expectation = true;
  }
  {
    name = "the same bound openings yield the same ruleset";
    outcome = ruleset_source [ bound_dns ] == ruleset_source [ bound_dns ];
    expectation = true;
  }
  {
    name = "a nftables filters the reverse path strictly by default";
    outcome = line_presence { } "fib saddr . mark . iif oif exists accept";
    expectation = true;
  }
  {
    name = "a loose reverse path filter weighs the mark alone";
    outcome = map (line_presence { reverse_path.filter = "looseness"; }) [
      "fib saddr . mark oif exists accept"
      "fib saddr . mark . iif oif exists accept"
    ];
    expectation = [
      true
      false
    ];
  }
  {
    name = "an absent reverse path filter leaves out its chain";
    outcome = line_presence {
      reverse_path.filter = null;
    } "chain reverse_path {";
    expectation = false;
  }
  {
    name = "a nftables trusts the loopback interface alone by default";
    outcome = filter (line: match "iifname .* accept" line != null) (
      ruleset_lines { }
    );
    expectation = [ "iifname \"lo\" accept" ];
  }
  {
    name = "a trusted interface reaches the input of the ruleset";
    outcome = line_presence {
      interfaces.trusted_names = [ "wg0" ];
    } "iifname \"wg0\" accept";
    expectation = true;
  }
  {
    name = "a nftables accepts echo requests by default and refuses them on request";
    outcome =
      map (settings: line_presence settings "icmp type echo-request accept")
        [
          { }
          { echo_request = false; }
        ];
    expectation = [
      true
      false
    ];
  }
  {
    name = "a refused echo request is refused over ICMPv6 as well";
    outcome = elem "echo-request" (
      split ", " (ruleset_text { echo_request = false; } [ ])
    );
    expectation = false;
  }
  {
    name = "an input that rejects resets a connection of TCP";
    outcome = map (settings: line_presence settings "reject") [
      { }
      { input.policy = "rejection"; }
    ];
    expectation = [
      false
      true
    ];
  }
  {
    name = "a nftables forwards everything by default and filters on request";
    outcome = map (settings: line_presence settings "chain forward {") [
      { }
      { forwarding.policy = "drop"; }
    ];
    expectation = [
      false
      true
    ];
  }
  {
    name = "a filtered forwarding admits a bridge and a trusted interface";
    outcome =
      let
        lines = offered_lines {
          forwarding.policy = "drop";
          interfaces.trusted_names = [ "wg0" ];
        } [ { bridges = [ "virbr0" ]; } ];
      in
      map (line: elem line lines) [
        "iifname \"wg0\" accept"
        "iifname \"virbr0\" accept"
      ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "a range and the sources of an opening reach the ruleset";
    outcome =
      map
        (line_presence {
          openings = [
            {
              protocol = "user_datagram_protocol";
              range = {
                start = 60000;
                end = 61000;
              };
              sources = [
                "192.168.178.0/24"
                "fd00::/8"
              ];
            }
          ];
        })
        [
          "ip saddr { 192.168.178.0/24 } udp dport { 60000-61000 } accept"
          "ip6 saddr { fd00::/8 } udp dport { 60000-61000 } accept"
        ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "the ports of every interface share one rule in the order of their numbers";
    outcome = line_presence {
      openings = [
        (ssh_opening // { port = 443; })
        ssh_opening
      ];
    } "tcp dport { 22, 443 } accept";
    expectation = true;
  }
]

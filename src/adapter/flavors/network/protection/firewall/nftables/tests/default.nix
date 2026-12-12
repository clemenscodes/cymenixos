{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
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
    settings: contributions:
    nftables.implementation {
      node = firewall_node settings;
      settings = { };
      dependencies = { };
      inherit contributions;
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  implementation =
    connection_tracking:
    outcome_settings {
      inherit connection_tracking;
      openings = [ ssh_opening ];
    } [ ];
  strict = implementation "strictness";
  dns_opening = {
    protocol = "user_datagram_protocol";
    port = 53;
  };
  bound_dns = dns_opening // {
    interface = "virbr0";
  };
  ruleset_text =
    settings: contributions:
    (head (hierarchy (outcome_settings settings contributions)).configuration_files)
    .source;
  ruleset_source_contributed =
    contributions: ruleset_text { openings = [ ssh_opening ]; } contributions;
  ruleset_source = openings: ruleset_source_contributed [ { inherit openings; } ];
  ruleset_lines = settings: contributed_lines settings [ ];
  contributed_lines =
    settings: contributions:
    let
      lines = filter isString (split "\n" (ruleset_text settings contributions));
      trimmed_line = line: head (match " *(.*)" line);
    in
    filter text_presence (map trimmed_line lines);
  text_presence = text: text != "";
  line_presence = settings: line: elem line (ruleset_lines settings);
  tolerant = implementation "tolerance";
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  receiver_contribution =
    outcome: receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence outcome.contributions)).value;
  hierarchy = outcome: receiver_contribution outcome "flavors.base.hierarchy";
  kernel_work = outcome: receiver_contribution outcome "flavors.startup.kernel";
  steps = outcome: (hierarchy outcome).steps.transition;
  step_name = step: step.name;
  argument_text = argument: argument.text;
  load_step = head (steps strict);
in
[
  {
    name = "a nftables contributes to the hierarchy and to the kernel";
    outcome = map receiver_name strict.contributions;
    expectation = [
      "flavors.startup.kernel"
      "flavors.base.hierarchy"
    ];
  }
  {
    name = "a nftables forbids the module ip_tables to the kernel";
    outcome = (kernel_work strict).modules.refusals;
    expectation = [ "ip_tables" ];
  }
  {
    name = "a nftables installs its ruleset as the file nftables.conf";
    outcome = map (file: file.path) (hierarchy strict).configuration_files;
    expectation = [ "/etc/nftables.conf" ];
  }
  {
    name = "a nftables loads its ruleset after the activation";
    outcome = {
      inherit (load_step) name predecessors;
      program = baseNameOf load_step.invocation.program;
      arguments = map argument_text load_step.invocation.arguments;
    };
    expectation = {
      name = "firewall_ruleset";
      predecessors = [ "activation" ];
      program = "nft";
      arguments = [
        "--file"
        "/etc/nftables.conf"
      ];
    };
  }
  {
    name = "a nftables with strictness loads its ruleset and nothing else";
    outcome = map step_name (steps strict);
    expectation = [ "firewall_ruleset" ];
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
      ruleset_source_contributed [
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
      reverse_path.filter = "absence";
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
      interfaces.trusted = [ "wg0" ];
    } "iifname \"wg0\" accept";
    expectation = true;
  }
  {
    name = "a nftables accepts echo requests by default and refuses them on request";
    outcome =
      map (settings: line_presence settings "icmp type echo-request accept")
        [
          { }
          { echo_request = "refusal"; }
        ];
    expectation = [
      true
      false
    ];
  }
  {
    name = "a refused echo request is refused over ICMPv6 as well";
    outcome = elem "echo-request" (
      split ", " (ruleset_text { echo_request = "refusal"; } [ ])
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
        lines = contributed_lines {
          forwarding.policy = "drop";
          interfaces.trusted = [ "wg0" ];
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
                first = 60000;
                last = 61000;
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

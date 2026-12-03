{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    filter
    head
    ;
  node_path = "flavors/network/protection/firewall";
  nftables = cymenixos.tree.nodes.${node_path}.adapters.nftables;
  implementation =
    connection_tracking:
    opened implementation_openings {
      inherit connection_tracking;
    };
  implementation_openings = [ ];
  opened =
    contributed_openings:
    { connection_tracking }:
    nftables.implementation {
      node = {
        inherit connection_tracking;
        openings = [
          {
            protocol = "transmission_control_protocol";
            port = 22;
          }
        ];
      };
      settings = { };
      dependencies = { };
      contributions = [ { openings = contributed_openings; } ];
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  strict = implementation "strictness";
  dns_opening = {
    protocol = "user_datagram_protocol";
    port = 53;
  };
  bound_dns = dns_opening // {
    interface = "virbr0";
  };
  ruleset_source_contributed =
    contributions:
    let
      outcome = nftables.implementation {
        node = {
          connection_tracking = "strictness";
          openings = [
            {
              protocol = "transmission_control_protocol";
              port = 22;
            }
          ];
        };
        inherit contributions;
      };
    in
    (head (hierarchy outcome).configuration_files).source;
  ruleset_source =
    openings:
    let
      outcome = opened openings { connection_tracking = "strictness"; };
    in
    (head (hierarchy outcome).configuration_files).source;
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
    outcome = (kernel_work strict).blacklisted_modules;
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
]

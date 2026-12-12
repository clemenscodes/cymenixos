{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    filter
    head
    isString
    match
    split
    ;
  text_packages = cymenixos.packages // {
    writeText = _: text: text;
  };
  chrony = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  synchronization = import ../../. { inherit cymenixos; };
  configuration_lines =
    node_settings:
    let
      outcome = chrony.implementation {
        node = cymenixos.filling {
          type = synchronization.settings;
          value = node_settings;
        };
        settings = { };
        dependencies = { };
        contributions = [ ];
        collection = { };
        entries = { };
        manifest = { };
        context = { };
      };
      outcome_hierarchy =
        (head (filter hierarchy_presence outcome.contributions)).value;
      inherit (head outcome_hierarchy.configuration_files) source;
    in
    filter isString (split "\n" source);
  hierarchy_presence =
    contribution: receiver_name contribution == "flavors.base.hierarchy";
  client_implementation = chrony.implementation {
    node = cymenixos.filling {
      type = synchronization.settings;
      value.clients.networks = [
        "192.168.178.0/24"
        "fd00::/8"
      ];
    };
    settings = { };
    dependencies = { };
    contributions = [ ];
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  firewall_presence =
    contribution:
    receiver_name contribution == "flavors.network.protection.firewall";
  client_firewall =
    (head (filter firewall_presence client_implementation.contributions)).value;
  client_hierarchy =
    (head (filter hierarchy_presence client_implementation.contributions)).value;
  client_source = (head client_hierarchy.configuration_files).source;
  client_line = line: isString line && match "allow .*" line != null;
  implementation = chrony.implementation {
    node = {
      servers = [
        {
          name = "time.example.org";
          kind = "pool";
          burst = "initial";
          authentication = "absence";
        }
      ];
      step = {
        threshold.milliseconds = 1000;
        limit = 3;
      };
      hardware_clock.synchronization = true;
      clients.networks = [ ];
    };
    settings = { };
    dependencies = { };
    contributions = [ ];
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  receiver_contribution =
    receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence implementation.contributions)).value;
  hierarchy = receiver_contribution "flavors.base.hierarchy";
  service = head (receiver_contribution "flavors.startup.init").services;
  step = head hierarchy.steps.transition;
  argument_text = argument: argument.text;
  configuration_source = (head hierarchy.configuration_files).source;
  source_line = line: isString line && match "pool .*" line != null;
  source_lines = filter source_line (split "\n" configuration_source);
in
[
  {
    name = "a chrony contributes to the init and to the hierarchy";
    outcome = map receiver_name implementation.contributions;
    expectation = [
      "flavors.startup.init"
      "flavors.base.hierarchy"
    ];
  }
  {
    name = "a chrony runs as the service chrony of the account chrony";
    outcome = {
      inherit (service) name;
      program = baseNameOf service.invocation.program;
      arguments = map argument_text service.invocation.arguments;
    };
    expectation = {
      name = "chrony";
      program = "chronyd";
      arguments = [
        "-d"
        "-u"
        "chrony"
        "-f"
        "/etc/chrony.conf"
      ];
    };
  }
  {
    name = "a chrony installs its configuration file and its account";
    outcome = {
      files = map (file: file.path) hierarchy.configuration_files;
      accounts = hierarchy.service_accounts;
    };
    expectation = {
      files = [ "/etc/chrony.conf" ];
      accounts = [
        {
          name = "chrony";
          home = "/var/lib/chrony";
        }
      ];
    };
  }
  {
    name = "a chrony creates the directories of its state after the activation";
    outcome = {
      inherit (step) name predecessors;
      arguments = map argument_text step.invocation.arguments;
    };
    expectation = {
      name = "clock_state";
      predecessors = [ "activation" ];
      arguments = [
        "--directory"
        "--owner=chrony"
        "--mode=0750"
        "/var/lib/chrony"
        "/run/chrony"
      ];
    };
  }
  {
    name = "a chrony queries every server as a pool";
    outcome = source_lines;
    expectation = [ "pool time.example.org iburst" ];
  }
  {
    name = "a chrony steps the clock and keeps the clock of the hardware in line by default";
    outcome = configuration_lines { };
    expectation = [
      "pool pool.ntp.org iburst"
      "driftfile /var/lib/chrony/drift"
      "ntsdumpdir /var/lib/chrony"
      "makestep 1 3"
      "rtcsync"
      ""
    ];
  }
  {
    name = "declared servers, step and clock of the hardware reach the configuration";
    outcome = configuration_lines {
      servers = [
        {
          name = "time.cloudflare.com";
          kind = "server";
          authentication = "network_time_security";
        }
        {
          name = "ptbtime1.ptb.de";
          burst = "absence";
        }
      ];
      step = {
        threshold.milliseconds = 500;
        limit = -1;
      };
      hardware_clock.synchronization = false;
    };
    expectation = [
      "server time.cloudflare.com iburst nts"
      "pool ptbtime1.ptb.de"
      "driftfile /var/lib/chrony/drift"
      "ntsdumpdir /var/lib/chrony"
      "makestep 0.5 -1"
      ""
    ];
  }
  {
    name = "a chrony serves no clients by default";
    outcome = filter client_line (split "\n" configuration_source);
    expectation = [ ];
  }
  {
    name = "declared networks of clients reach the configuration and open the port of NTP to them";
    outcome = {
      lines = filter client_line (split "\n" client_source);
      inherit (client_firewall) openings;
    };
    expectation = {
      lines = [
        "allow 192.168.178.0/24"
        "allow fd00::/8"
      ];
      openings = [
        {
          protocol = "user_datagram_protocol";
          port = 123;
          sources = [
            "192.168.178.0/24"
            "fd00::/8"
          ];
        }
      ];
    };
  }
  {
    name = "a chrony without a step only slews the clock";
    outcome = configuration_lines { step = null; };
    expectation = [
      "pool pool.ntp.org iburst"
      "driftfile /var/lib/chrony/drift"
      "ntsdumpdir /var/lib/chrony"
      "rtcsync"
      ""
    ];
  }
]

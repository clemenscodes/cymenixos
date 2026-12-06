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
  implementation = chrony.implementation {
    node.servers = [ "time.example.org" ];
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
]

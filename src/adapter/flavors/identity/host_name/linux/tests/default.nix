{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    elemAt
    length
    map
    ;
  adapter = cymenixos.tree.nodes."flavors/identity/host_name".adapters.linux;
  outcome = adapter.implementation { node.name = "workstation"; };
  hierarchy = (elemAt outcome.contributions 0).value;
  step = elemAt hierarchy.steps.transition 0;
  loopback_step = elemAt hierarchy.steps.transition 1;
  contributions_for =
    name: (adapter.implementation { node = { inherit name; }; }).contributions;
  hierarchy_for = name: (elemAt (contributions_for name) 0).value;
  name_file = name: (elemAt (hierarchy_for name).configuration_files 0).source;
  host_tables = name: (hierarchy_for name).host_names.tables;
in
[
  {
    name = "the host name contributes to the hierarchy alone";
    outcome = map (
      contribution: concatStringsSep "." contribution.receiver.path
    ) outcome.contributions;
    expectation = [ "flavors.base.hierarchy" ];
  }
  {
    name = "the host name places its name below the etc";
    outcome = map (file: file.path) hierarchy.configuration_files;
    expectation = [ "/etc/hostname" ];
  }
  {
    name = "the host name hands the hierarchy one table of hosts";
    outcome = length hierarchy.host_names.tables;
    expectation = 1;
  }
  {
    name = "another name yields another table of hosts";
    outcome = host_tables "workstation" == host_tables "laptop";
    expectation = false;
  }
  {
    name = "the host name sets itself and its loopback in the transition";
    outcome = map (
      transition_step: transition_step.name
    ) hierarchy.steps.transition;
    expectation = [
      "host_name"
      "loopback"
    ];
  }
  {
    name = "the step of the host name runs hostname with the name";
    outcome = {
      program = baseNameOf step.invocation.program;
      arguments = map (argument: argument.text) step.invocation.arguments;
    };
    expectation = {
      program = "hostname";
      arguments = [ "workstation" ];
    };
  }
  {
    name = "the loopback step raises the interface of the addresses of the table";
    outcome = {
      program = baseNameOf loopback_step.invocation.program;
      arguments = map (argument: argument.text) loopback_step.invocation.arguments;
    };
    expectation = {
      program = "ip";
      arguments = [
        "link"
        "set"
        "dev"
        "lo"
        "up"
      ];
    };
  }
  {
    name = "another name yields another file of the host name";
    outcome = name_file "workstation" == name_file "laptop";
    expectation = false;
  }
]

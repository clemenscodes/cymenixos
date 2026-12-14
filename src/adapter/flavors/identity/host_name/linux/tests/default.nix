{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elemAt
    head
    length
    map
    ;
  adapter = cymenixos.tree.nodes."flavors/identity/host_name".adapters.linux;
  outcome = adapter.implementation { node.name = "workstation"; };
  root_work = head outcome.interface.realization.root;
  host_name_invocation = elemAt root_work.phases.transition 0;
  realization_for =
    name:
    (adapter.implementation { node = { inherit name; }; }).interface.realization;
  root_work_for = name: head (realization_for name).root;
  name_file = name: (elemAt (root_work_for name).configuration_files 0).source;
  host_tables = name: (root_work_for name).host_names.tables;
in
[
  {
    name = "the host name offers its realization in the channels probes and root";
    outcome = attrNames outcome.interface.realization;
    expectation = [
      "probes"
      "root"
    ];
  }
  {
    name = "the host name offers a probe that expects its name";
    outcome = map (
      probe: probe.expectation
    ) (head outcome.interface.realization.probes).probes;
    expectation = [ "host name workstation" ];
  }
  {
    name = "the host name places its name below the etc";
    outcome = map (file: file.path) root_work.configuration_files;
    expectation = [ "/etc/hostname" ];
  }
  {
    name = "the host name offers the root one table of hosts";
    outcome = length root_work.host_names.tables;
    expectation = 1;
  }
  {
    name = "another name yields another table of hosts";
    outcome = host_tables "workstation" == host_tables "laptop";
    expectation = false;
  }
  {
    name = "the host name sets itself in the transition and leaves the loopback to the root";
    outcome = length root_work.phases.transition;
    expectation = 1;
  }
  {
    name = "the invocation of the host name runs hostname with the name";
    outcome = {
      program = baseNameOf host_name_invocation.program;
      arguments = map (argument: argument.text) host_name_invocation.arguments;
    };
    expectation = {
      program = "hostname";
      arguments = [ "workstation" ];
    };
  }
  {
    name = "another name yields another file of the host name";
    outcome = name_file "workstation" == name_file "laptop";
    expectation = false;
  }
]

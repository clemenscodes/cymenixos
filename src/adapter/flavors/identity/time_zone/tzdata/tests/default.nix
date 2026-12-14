{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    head
    map
    parseDrvName
    removeAttrs
    ;
  adapter = cymenixos.tree.nodes."flavors/identity/time_zone".adapters.tzdata;
  outcome = adapter.implementation { node.name = "Europe/Berlin"; };
  root_work = head outcome.interface.realization.root;
  program_name = program: (parseDrvName program.name).name;
in
[
  {
    name = "the time zone offers its realization in the channel root alone";
    outcome = attrNames outcome.interface.realization;
    expectation = [ "root" ];
  }
  {
    name = "the time zone brings the database of tzdata alone, without the tools glibc has";
    outcome = map (program: {
      name = program_name program;
      inherit (program) outputName;
    }) root_work.programs;
    expectation = [
      {
        name = "tzdata";
        outputName = "out";
      }
    ];
  }
  {
    name = "the time zone links the local time to the zone of the node";
    outcome = root_work.links;
    expectation = [
      {
        path = "/etc/localtime";
        target = "/usr/share/zoneinfo/Europe/Berlin";
      }
    ];
  }
  {
    name = "the time zone points the variable TZDIR to the zone directory";
    outcome = root_work.session_variables;
    expectation = [
      {
        name = "TZDIR";
        value = "/usr/share/zoneinfo";
      }
    ];
  }
  {
    name = "the time zone offers the name of its zone";
    outcome = removeAttrs outcome.interface [ "realization" ];
    expectation.name = "Europe/Berlin";
  }
]

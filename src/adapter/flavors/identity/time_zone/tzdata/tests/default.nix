{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    elemAt
    map
    parseDrvName
    ;
  adapter = cymenixos.tree.nodes."flavors/identity/time_zone".adapters.tzdata;
  outcome = adapter.implementation { node.name = "Europe/Berlin"; };
  hierarchy = (elemAt outcome.contributions 0).value;
  program_name = program: (parseDrvName program.name).name;
in
[
  {
    name = "the time zone contributes to the hierarchy alone";
    outcome = map (
      contribution: concatStringsSep "." contribution.receiver.path
    ) outcome.contributions;
    expectation = [ "flavors.base.hierarchy" ];
  }
  {
    name = "the time zone brings the database of tzdata alone, without the tools glibc has";
    outcome = map (program: {
      name = program_name program;
      inherit (program) outputName;
    }) hierarchy.programs;
    expectation = [
      {
        name = "tzdata";
        outputName = "out";
      }
    ];
  }
  {
    name = "the time zone links the local time to the zone of the node";
    outcome = hierarchy.links;
    expectation = [
      {
        path = "/etc/localtime";
        target = "/usr/share/zoneinfo/Europe/Berlin";
      }
    ];
  }
  {
    name = "the time zone points the variable TZDIR to the zone directory";
    outcome = hierarchy.session_variables;
    expectation = [
      {
        name = "TZDIR";
        value = "/usr/share/zoneinfo";
      }
    ];
  }
  {
    name = "the time zone offers the name of its zone";
    outcome = outcome.interface;
    expectation.name = "Europe/Berlin";
  }
]

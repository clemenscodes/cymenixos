{ core, platform }:
let
  inherit (builtins)
    concatStringsSep
    elemAt
    map
    parseDrvName
    ;
  inherit (core.module_system) filling;
  adapter = platform.tree.nodes."flavors/base/manual_pages".adapters.man_db;
  outcome = adapter.implementation { };
  hierarchy = (elemAt outcome.contributions 0).value;
  program_name = program: (parseDrvName program.name).name;
in
[
  {
    name = "man db has no setting";
    outcome = filling {
      type = adapter.settings;
      value = { };
    };
    expectation = { };
  }
  {
    name = "man db contributes to the hierarchy alone";
    outcome = map (
      contribution: concatStringsSep "." contribution.receiver.path
    ) outcome.contributions;
    expectation = [ "flavors.base.hierarchy" ];
  }
  {
    name = "man db is a program of the hierarchy";
    outcome = map program_name hierarchy.programs;
    expectation = [ "man-db" ];
  }
  {
    name = "the hierarchy installs the manual output of every program";
    outcome = hierarchy.package_outputs;
    expectation = [ "man" ];
  }
  {
    name = "man db places its configuration at the etc of the flavor";
    outcome = map (file: file.path) hierarchy.configuration_files;
    expectation = [ "/etc/man_db.conf" ];
  }
]

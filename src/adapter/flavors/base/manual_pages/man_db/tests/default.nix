{ cymenixos, ... }:
let
  inherit (builtins)
    head
    map
    parseDrvName
    ;
  inherit (cymenixos) filling;
  adapter = cymenixos.tree.nodes."flavors/base/manual_pages".adapters.man_db;
  outcome = adapter.implementation { };
  root_work = head outcome.interface.realization.root;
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
    name = "man db offers the channel root alone";
    outcome = adapter.realizations;
    expectation = [ "root" ];
  }
  {
    name = "man db is a program of the root";
    outcome = map program_name root_work.programs;
    expectation = [ "man-db" ];
  }
  {
    name = "the root installs the manual output of every program";
    outcome = root_work.package_outputs;
    expectation = [ "man" ];
  }
  {
    name = "man db places its configuration at the etc of the flavor";
    outcome = map (file: file.path) root_work.configuration_files;
    expectation = [ "/etc/man_db.conf" ];
  }
]

{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    fromJSON
    head
    length
    match
    toJSON
    ;
  inherit (cymenixos) process;
  plan_file.executable = name: plan: "/plan/${name}/${toJSON plan}";
  plan = import ../. {
    cymenixos = cymenixos // {
      inherit plan_file;
    };
  };
  handoff = process.invocation "/usr/bin/daemon" [ "--foreground" ];
  step = process.step "prepare" (process.invocation "/usr/bin/prepare" [ ]) { };
  node = {
    steps = [ step ];
    inherit handoff;
    rescue = null;
    output = "log";
  };
  outcome =
    stated_node:
    plan.implementation {
      node = stated_node;
      entries.program = "daemon";
    };
  program_service =
    stated_node:
    let
      inherit (outcome stated_node) contributions;
    in
    head (head contributions).value.services;
  inherit (outcome node) contributions;
  service = program_service node;
  console_service = program_service (node // { output = "console"; });
  plan_pattern = "/plan/service-daemon/(.*)";
  plan_text = head (match plan_pattern service.invocation.program);
in
[
  {
    name = "the plan service contributes to the init alone";
    outcome = map (contribution: contribution.receiver.key) contributions;
    expectation = [ "flavors.(flavor).startup.init" ];
  }
  {
    name = "the plan service yields one service named by its program";
    outcome = {
      count = length (head contributions).value.services;
      inherit (service) name;
    };
    expectation = {
      count = 1;
      name = "daemon";
    };
  }
  {
    name = "a program that writes to its log keeps it under its own name";
    outcome = service.log;
    expectation.name = "daemon";
  }
  {
    name = "a program that reports to the console keeps no log";
    outcome = console_service.log;
    expectation = null;
  }
  {
    name = "the service runs the plan file of its program without arguments";
    outcome = attrNames service.invocation;
    expectation = [ "program" ];
  }
  {
    name = "the plan file of a program states its steps, handoff and rescue";
    outcome = fromJSON plan_text;
    expectation = fromJSON (toJSON {
      steps = [ step ];
      inherit handoff;
      rescue = null;
    });
  }
]

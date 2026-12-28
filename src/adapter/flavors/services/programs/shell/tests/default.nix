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
  invocation_program.executable =
    arguments: "/program/${arguments.name}/${toJSON arguments}";
  shell = import ../. {
    cymenixos = cymenixos // {
      linux = cymenixos.linux // {
        inherit invocation_program;
      };
    };
  };
  handoff = process.invocation "/usr/bin/daemon" [ "--foreground" ];
  preparation = process.invocation "/usr/bin/prepare" [ ];
  node = {
    invocations = [ preparation ];
    inherit handoff;
    rescue = null;
    output = "log";
  };
  outcome =
    stated_node:
    shell.implementation {
      node = stated_node;
      entries.program = "daemon";
    };
  program_service =
    stated_node:
    head (head (outcome stated_node).interface.realization.services).services;
  inherit ((outcome node).interface) realization;
  service = program_service node;
  console_service = program_service (node // { output = "console"; });
  program_pattern = "/program/service-daemon/(.*)";
  program_text = head (match program_pattern service.invocation.program);
in
[
  {
    name = "the shell service offers its realization in the channel services alone";
    outcome = attrNames realization;
    expectation = [ "services" ];
  }
  {
    name = "the shell service yields one service named by its program";
    outcome = {
      count = length (head realization.services).services;
      inherit (service) name;
    };
    expectation = {
      count = 1;
      name = "daemon";
    };
  }
  {
    name = "a program that writes to its log retains it under its own name";
    outcome = service.log;
    expectation.name = "daemon";
  }
  {
    name = "a program that reports to the console retains no log";
    outcome = console_service.log;
    expectation = null;
  }
  {
    name = "the service runs the shell program of its entry without arguments";
    outcome = attrNames service.invocation;
    expectation = [ "program" ];
  }
  {
    name = "the shell program of an entry states its invocations, handoff and rescue";
    outcome = fromJSON program_text;
    expectation = fromJSON (toJSON {
      name = "service-daemon";
      invocations = [ preparation ];
      inherit handoff;
      rescue = null;
    });
  }
]

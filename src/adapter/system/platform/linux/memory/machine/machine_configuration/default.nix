{ configuration, status }:
{
  processor,
  authorized_keys,
  terminals,
  network_interfaces ? { },
  extension ? { },
}:
let
  memory_configuration = configuration {
    directory = ../.;
    self = null;
  };
  inherit (memory_configuration) system flavors;
  inherit (flavors) console;
  inherit (console) network services;
  inherit (network) remote;
  status_invocation = status.invocation remote.shell.host_key.file terminals;
  processor_node = if processor == null then { } else { inherit processor; };
  hardware = system.hardware // { inherit network_interfaces; } // processor_node;
  status_program = services.programs.status // {
    handoff = status_invocation;
    rescue = status_invocation;
  };
  shell = remote.shell // {
    authorized_keys.root = authorized_keys;
  };
  machine_console =
    console
    // {
      network = network // {
        remote = remote // {
          inherit shell;
        };
      };
      services = services // {
        programs = services.programs // {
          status = status_program;
        };
      };
    }
    // extension;
in
memory_configuration
// {
  system = system // {
    inherit hardware;
  };
  flavors = flavors // {
    console = machine_console;
  };
}

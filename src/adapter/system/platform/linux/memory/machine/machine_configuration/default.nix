{ configuration, status }:
{
  processor,
  authorized_keys,
  terminals,
  network_interfaces ? { },
  host_name ? null,
  discovery_domain ? "local",
  ethernet ? { },
  extension ? { },
}:
let
  memory_configuration = configuration {
    directory = ../.;
    self = null;
  };
  inherit (memory_configuration) system flavors;
  inherit (flavors) console;
  inherit (console) identity network services;
  inherit (network) connection names remote;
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
  machine_host_name =
    if host_name == null then
      identity.host_name
    else
      identity.host_name // { name = host_name; };
  discovery = names.discovery // {
    domains.name = discovery_domain;
  };
  machine_console =
    console
    // {
      identity = identity // {
        host_name = machine_host_name;
      };
      network = network // {
        connection = connection // {
          inherit ethernet;
        };
        names = names // {
          inherit discovery;
        };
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

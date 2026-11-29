{
  core,
  packages,
  ...
}: let
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  terminal_type = terminal:
    if builtins.substring 0 4 terminal == "ttyS"
    then "vt100"
    else "linux";
in
  adapter {
    port = core.services.ports.terminal_login;
    name = "agetty";
    receivers = [core.services.ports.service_manager];
    implementation = {settings, ...}: {
      contributions = [
        (contribution core.services.ports.service_manager {
          services =
            map (terminal: {
              name = "getty-${terminal}";
              invocation = process.invocation "${packages.util-linux}/bin/agetty" ["--noclear" "--keep-baud" terminal "115200,38400,9600" (terminal_type terminal)];
            })
            settings.terminals;
        })
      ];
    };
  }

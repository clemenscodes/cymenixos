{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    ;
  inherit (cymenixos.linux.structures.generation) configuration_file;
  inherit (cymenixos.packages) busybox;
  applet = name: "${busybox}/bin/${name}";
in
adapter {
  port = ports.flavors.base.userland;
  name = "busybox";
  kernel_interfaces = [ "linux" ];
  realizations = [ "userland" ];
  settings = structure "busybox" {
    configuration_files = structure.list_field configuration_file;
  };
  implementation =
    { node, settings, ... }:
    {
      interface.realization.userland = [
        {
          shell = {
            program = applet "sh";
            login = {
              default_path = "/bin/sh";
              paths = [ "/bin/sh" ];
            };
            refusal = "/usr/bin/nologin";
          };
          packages = [ busybox ] ++ node.programs;
          inherit (settings) configuration_files;
          privileged_programs = [ ];
          commands = {
            memory_mount = process.invocation (applet "mount") [
              "-t"
              "tmpfs"
              "tmpfs"
            ];
            directory_creation = process.invocation (applet "mkdir") [ "-p" ];
          };
        }
      ];
    };
}

{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports process;
  inherit (cymenixos.packages) busybox;
  applet = name: "${busybox}/bin/${name}";
in
adapter {
  port = ports.flavors.base.userland;
  name = "busybox";
  implementation = _: {
    interface = {
      shell = {
        program = applet "sh";
        login = {
          default_path = "/bin/sh";
          paths = [ "/bin/sh" ];
        };
        refusal = "/usr/bin/nologin";
      };
      packages = [ busybox ];
      privileged_programs = [ ];
      commands = {
        memory_mount = process.invocation (applet "mount") [
          "-t"
          "tmpfs"
          "tmpfs"
        ];
        directory_creation = process.invocation (applet "mkdir") [ "-p" ];
        marker = process.invocation (applet "true") [ ];
      };
    };
  };
}

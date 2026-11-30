{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) busybox;
  inherit (core.module_system) adapter;
  inherit (core) process;
  applet = name: "${busybox}/bin/${name}";
in
adapter {
  port = ports.flavors.base.userland;
  name = "busybox";
  implementation = _: {
    interface = {
      shell = {
        program = applet "sh";
        login_paths = [ "/bin/sh" ];
        refusal = applet "nologin";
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

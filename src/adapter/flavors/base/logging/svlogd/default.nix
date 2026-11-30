{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) runit;
  inherit (core.module_system) adapter;
  inherit (core) process;
in
adapter {
  port = ports.flavors.base.logging;
  name = "svlogd";
  implementation = _: {
    interface = {
      recorder = process.invocation "${runit}/bin/svlogd" [ "-tt" ];
      directory = "/var/log";
    };
  };
}

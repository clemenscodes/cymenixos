{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports process;
  inherit (cymenixos.packages) runit;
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

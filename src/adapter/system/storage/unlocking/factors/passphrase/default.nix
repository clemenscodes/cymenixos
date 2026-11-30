{
  core,
  ports,
  ...
}:
let
  inherit (core.module_system) adapter;
in
adapter {
  port = ports.system.storage.unlocking.factors;
  name = "passphrase";
  implementation = _: {
    interface.key = {
      origin = "console";
      path = null;
    };
  };
}

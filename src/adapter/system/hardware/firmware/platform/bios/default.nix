{
  core,
  ports,
  ...
}:
let
  inherit (core.module_system) adapter;
in
adapter {
  port = ports.system.hardware.firmware.platform;
  name = "bios";
  implementation = _: {
    interface.start = "boot_sector";
  };
}

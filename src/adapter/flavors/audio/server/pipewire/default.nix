{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) alsa-utils pipewire;
  inherit (core.module_system) adapter contribution type;
  inherit (ports.flavors) audio base hardware;
  inherit (ports.flavors.security) realtime_priority;
in
adapter {
  port = audio.server;
  name = "pipewire";
  dependencies.realtime_priority = type.adapter realtime_priority;
  receivers = [
    hardware.devices
    base.hierarchy
  ];
  implementation = _: {
    contributions = [
      (contribution hardware.devices {
        rules.derivations = [ pipewire ];
      })
      (contribution base.hierarchy {
        programs = [ alsa-utils ];
      })
    ];
  };
}

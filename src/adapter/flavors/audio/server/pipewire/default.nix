{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.packages) alsa-utils pipewire;
  inherit (cymenixos.ports.flavors) audio;
  inherit (cymenixos.ports.flavors.security) realtime_priority;
in
adapter {
  port = audio.server;
  name = "pipewire";
  dependencies.realtime_priority = type.adapter realtime_priority;
  kernel_interfaces = [ "linux" ];
  realizations = [
    "devices"
    "root"
  ];
  required_realizations = [ "root" ];
  settings = structure "pipewire" {
    package = field type.derivation { default = pipewire; };
  };
  implementation =
    { settings, ... }:
    {
      interface = {
        protocols = [
          "pulseaudio"
          "alsa"
          "jack"
        ];
        realization = {
          devices = [ { rules.derivations = [ settings.package ]; } ];
          root = [ { programs = [ alsa-utils ]; } ];
        };
      };
    };
}

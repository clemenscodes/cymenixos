{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (cymenixos.packages) alsa-utils pipewire;
  inherit (cymenixos.ports.flavors) audio base hardware;
  inherit (cymenixos.ports.flavors.security) realtime_priority;
in
adapter {
  port = audio.server;
  name = "pipewire";
  dependencies.realtime_priority = type.adapter realtime_priority;
  receivers = [
    hardware.devices
    base.hierarchy
  ];
  settings = structure "pipewire" {
    package = field type.derivation { default = pipewire; };
  };
  implementation =
    { settings, ... }:
    {
      interface = {
        inherit (settings) package;
        protocols = [
          "pipewire"
          "pulseaudio"
          "alsa"
          "jack"
        ];
      };
      contributions = [
        (contribution hardware.devices {
          rules.derivations = [ settings.package ];
        })
        (contribution base.hierarchy {
          programs = [ alsa-utils ];
        })
      ];
    };
}

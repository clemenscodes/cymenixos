{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) speechd;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core) process;
in
adapter {
  port = ports.flavors.audio.speech_synthesizer;
  name = "speech_dispatcher";
  receivers = [
    ports.flavors.session.account_services
    ports.flavors.base.hierarchy
  ];
  settings = structure "speech_dispatcher" {
    package = field type.derivation { default = speechd; };
  };
  implementation =
    { settings, ... }:
    let
      inherit (settings) package;
      service = {
        name = "speech_dispatcher";
        invocation = process.invocation "${package}/bin/speech-dispatcher" [
          "--run-single"
          "--timeout"
          "0"
        ];
      };
    in
    {
      contributions = [
        (contribution ports.flavors.session.account_services {
          services.login = [ service ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ package ];
          configuration_files = [
            {
              path = "/etc/speech-dispatcher";
              source = "${package}/etc/speech-dispatcher";
            }
          ];
        })
      ];
    };
}

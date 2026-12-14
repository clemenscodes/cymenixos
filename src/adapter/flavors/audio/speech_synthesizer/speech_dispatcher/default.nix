{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages) speechd;
  inherit (structure) field;
in
adapter {
  port = ports.flavors.audio.speech_synthesizer;
  name = "speech_dispatcher";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "account_services"
    "root"
  ];
  required_realizations = [ "root" ];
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
      interface.realization = {
        account_services = [ { services.login = [ service ]; } ];
        root = [
          {
            programs = [ package ];
            configuration_files = [
              {
                path = "/etc/speech-dispatcher";
                source = "${package}/etc/speech-dispatcher";
              }
            ];
          }
        ];
      };
    };
}

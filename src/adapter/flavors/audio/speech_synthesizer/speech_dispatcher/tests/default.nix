{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    elemAt
    map
    parseDrvName
    ;
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree) nodes;
  port_path = "flavors/audio/speech_synthesizer";
  adapter = nodes.${port_path}.adapters.speech_dispatcher;
  settings = filling {
    type = adapter.settings;
    value = { };
  };
  outcome = adapter.implementation {
    inherit settings;
    node = { };
  };
  service_offer = elemAt outcome.interface.realization.account_services 0;
  root_offer = elemAt outcome.interface.realization.root 0;
  service = elemAt service_offer.services.login 0;
  settings_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
in
[
  {
    name = "speech dispatcher uses the package speechd by default";
    outcome = (parseDrvName settings.package.name).name;
    expectation = "speech-dispatcher";
  }
  {
    name = "a package that is text is no setting of speech dispatcher";
    outcome = settings_errors { package = "speechd"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "speech dispatcher offers the services of the account and the root";
    outcome = adapter.realizations;
    expectation = [
      "account_services"
      "root"
    ];
  }
  {
    name = "the service of speech dispatcher runs in the foreground";
    outcome = {
      inherit (service) name;
      program = baseNameOf service.invocation.program;
      arguments = map (argument: argument.text) service.invocation.arguments;
    };
    expectation = {
      name = "speech_dispatcher";
      program = "speech-dispatcher";
      arguments = [
        "--run-single"
        "--timeout"
        "0"
      ];
    };
  }
  {
    name = "the configuration of speech dispatcher lives below its etc";
    outcome = map (file: file.path) root_offer.configuration_files;
    expectation = [ "/etc/speech-dispatcher" ];
  }
  {
    name = "speech dispatcher is a program of the root";
    outcome = map (program: program.name) root_offer.programs;
    expectation = [ settings.package.name ];
  }
]

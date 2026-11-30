{ core, platform }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    elemAt
    map
    parseDrvName
    ;
  inherit (core.module_system) filling type;
  inherit (platform.tree) nodes;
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
  receiver_text = contribution: concatStringsSep "." contribution.receiver.path;
  service_contribution = (elemAt outcome.contributions 0).value;
  hierarchy_contribution = (elemAt outcome.contributions 1).value;
  service = elemAt service_contribution.services.login 0;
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
    name = "speech dispatcher contributes to the services of the account";
    outcome = map receiver_text outcome.contributions;
    expectation = [
      "flavors.session.account_services"
      "flavors.base.hierarchy"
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
    outcome = map (file: file.path) hierarchy_contribution.configuration_files;
    expectation = [ "/etc/speech-dispatcher" ];
  }
  {
    name = "speech dispatcher is a program of the hierarchy";
    outcome = map (program: program.name) hierarchy_contribution.programs;
    expectation = [ settings.package.name ];
  }
]

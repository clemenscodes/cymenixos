{ cymenixos, platform, ... }:
let
  inherit (builtins) attrNames parseDrvName;
  inherit (cymenixos) error;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  adapter = cymenixos.tree.nodes."flavors/audio/server".adapters.pipewire;
  outcome = adapter.implementation { };
  devices_key = "flavors.(flavor).hardware.devices";
  hierarchy_key = "flavors.(flavor).base.hierarchy";
  devices = fixture.receiver_work devices_key outcome.contributions;
  hierarchy = fixture.receiver_work hierarchy_key outcome.contributions;
  receiver_key = receiver: receiver.key;
  package_name = package: (parseDrvName package.name).name;
  dependency_key = name: adapter.dependencies.${name}.port.key;
  audio_flavor.audio.server.adapter = "pipewire";
  security_flavor = {
    services.message_bus.adapter = "dbus";
    security = {
      realtime_priority.adapter = "rtkit";
      authorization.adapter = "polkit";
    };
  };
  granted_machine = fixture.machine {
    flavor = audio_flavor // security_flavor;
  };
  bare_machine = fixture.machine { flavor = audio_flavor; };
  error_summary = stated_error: {
    inherit (stated_error) variant path;
  };
in
[
  {
    name = "pipewire declares no settings of its own";
    outcome = adapter.settings.fields;
    expectation = { };
  }
  {
    name = "pipewire needs the realtime priority of its flavor";
    outcome = map dependency_key (attrNames adapter.dependencies);
    expectation = [ "flavors.(flavor).security.realtime_priority" ];
  }
  {
    name = "pipewire contributes to the devices and the hierarchy alone";
    outcome = map receiver_key adapter.receivers;
    expectation = [
      devices_key
      hierarchy_key
    ];
  }
  {
    name = "the rules of the devices come from pipewire";
    outcome = map package_name devices.rules.derivations;
    expectation = [ "pipewire" ];
  }
  {
    name = "the hierarchy receives the tools of the sound of the kernel alone";
    outcome = fixture.program_names [ hierarchy ];
    expectation = [ "alsa-utils" ];
  }
  {
    name = "a flavor with its realtime priority assembles pipewire";
    outcome = map error.description granted_machine.errors;
    expectation = [ ];
  }
  {
    name = "a flavor without its realtime priority refuses pipewire";
    outcome = map error_summary bare_machine.errors;
    expectation = [
      {
        variant = "dependency_absence";
        path = [
          "flavors"
          "console"
          "audio"
          "server"
        ];
      }
    ];
  }
]

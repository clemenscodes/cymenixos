{ cymenixos, platform, ... }:
let
  inherit (builtins) attrNames parseDrvName;
  inherit (cymenixos) error filling;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  adapter = cymenixos.tree.nodes."flavors/audio/server".adapters.pipewire;
  filled_settings =
    value:
    filling {
      type = adapter.settings;
      inherit value;
    };
  implementation =
    value: adapter.implementation { settings = filled_settings value; };
  outcome = implementation { };
  foreign_package = cymenixos.packages.emptyDirectory;
  foreign_outcome = implementation { package = foreign_package; };
  foreign_devices = fixture.receiver_work devices_key foreign_outcome.contributions;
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
    name = "pipewire serves the package of nixpkgs by default";
    outcome = package_name (filled_settings { }).package;
    expectation = "pipewire";
  }
  {
    name = "pipewire offers its package to the sound server of every person";
    outcome = package_name outcome.interface.package;
    expectation = "pipewire";
  }
  {
    name = "pipewire serves the protocols of pipewire, pulseaudio, alsa and jack";
    outcome = outcome.interface.protocols;
    expectation = [
      "pipewire"
      "pulseaudio"
      "alsa"
      "jack"
    ];
  }
  {
    name = "a package of the server reaches the interface and the rules of the devices";
    outcome = {
      inherit (foreign_outcome.interface) package;
      inherit (foreign_devices.rules) derivations;
    };
    expectation = {
      package = foreign_package;
      derivations = [ foreign_package ];
    };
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

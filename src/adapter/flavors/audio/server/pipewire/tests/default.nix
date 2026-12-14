{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins) attrNames head parseDrvName;
  inherit (cymenixos) error filling;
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
  foreign_devices = head foreign_outcome.interface.realization.devices;
  devices = head outcome.interface.realization.devices;
  root_work = head outcome.interface.realization.root;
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
    name = "pipewire serves the protocols of pulseaudio, alsa and jack";
    outcome = outcome.interface.protocols;
    expectation = [
      "pulseaudio"
      "alsa"
      "jack"
    ];
  }
  {
    name = "a package of the server reaches the rules of the devices, never the interface";
    outcome = {
      interface = removeAttrs foreign_outcome.interface [ "realization" ] ? package;
      inherit (foreign_devices.rules) derivations;
    };
    expectation = {
      interface = false;
      derivations = [ foreign_package ];
    };
  }
  {
    name = "pipewire needs the realtime priority of its flavor";
    outcome = map dependency_key (attrNames adapter.dependencies);
    expectation = [ "flavors.(flavor).security.realtime_priority" ];
  }
  {
    name = "pipewire offers the devices and the root of the interface linux alone";
    outcome = adapter.realizations;
    expectation = [
      "devices"
      "root"
    ];
  }
  {
    name = "the rules of the devices come from pipewire";
    outcome = map package_name devices.rules.derivations;
    expectation = [ "pipewire" ];
  }
  {
    name = "the root receives the tools of the sound of the kernel alone";
    outcome = fixture.program_names [ root_work ];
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

{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    attrNames
    head
    match
    ;
  offered_values =
    stated_instance:
    let
      inherit (stated_instance) realization;
      channel_values =
        channel: structure:
        map (
          value:
          cymenixos.filling {
            type = structure;
            inherit value;
          }
        ) (realization.${channel} or [ ]);
    in
    channel_values "desktop" cymenixos.linux.structures.channels.desktop
    ++ channel_values "home" cymenixos.linux.structures.channels.home;
  night_light_instance =
    night_light:
    fixture.instance {
      scope = "session";
      key = "desktop.night_light";
      flavor = fixture.desktop_flavor {
        adapter = "hyprland";
        night_light = {
          adapter = "hyprsunset";
        }
        // night_light;
      };
    };
  default_instance = night_light_instance { };
  declared_instance = night_light_instance {
    temperature = {
      minimum = 2500;
      maximum = 6500;
      warmth = 3400;
      increment = 250;
    };
    brightness.increment = 5;
  };
  inherit (default_instance.interface) commands;
  services = cymenixos.linux.field_values [
    "session"
    "services"
    "graphical_session"
  ] (offered_values default_instance);
  service = head services;
  argument_text = argument: argument.text;
  program_pattern = name: ".*/bin/${name}";
in
[
  {
    name = "hyprsunset assembles without an error";
    outcome = default_instance.errors;
    expectation = [ ];
  }
  {
    name = "hyprsunset requests the control protocol of the desktop and no adapter";
    outcome = cymenixos.linux.field_values [
      "control_protocols"
    ] (offered_values default_instance);
    expectation = [ "hyprland_socket" ];
  }
  {
    name = "hyprsunset installs hyprsunset for its user";
    outcome = fixture.program_names (offered_values default_instance);
    expectation = [ "hyprsunset" ];
  }
  {
    name = "hyprsunset runs neutral as a service of the graphical session of its user";
    outcome = {
      inherit (service) name;
      program =
        match (program_pattern "hyprsunset") service.invocation.program != null;
      arguments = map argument_text service.invocation.arguments;
    };
    expectation = {
      name = "hyprsunset";
      program = true;
      arguments = [ "--identity" ];
    };
  }
  {
    name = "hyprsunset states the range of its node in its interface";
    outcome = {
      inherit (declared_instance.interface) temperature brightness;
    };
    expectation = {
      temperature = {
        minimum = 2500;
        maximum = 6500;
        warmth = 3400;
        increment = 250;
      };
      brightness.increment = 5;
    };
  }
  {
    name = "hyprsunset offers a program in the store for every command of the night light";
    outcome = {
      names = attrNames commands;
      temperature =
        match (program_pattern "night-light-temperature") commands.temperature != null;
      identity =
        match (program_pattern "night-light-identity") commands.identity != null;
      brightness =
        match (program_pattern "night-light-brightness") commands.brightness != null;
      status = match (program_pattern "night-light-status") commands.status != null;
    };
    expectation = {
      names = [
        "brightness"
        "identity"
        "status"
        "temperature"
      ];
      temperature = true;
      identity = true;
      brightness = true;
      status = true;
    };
  }
]

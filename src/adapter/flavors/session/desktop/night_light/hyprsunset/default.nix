{ cymenixos, ... }:
let
  inherit (packages) gnugrep writeShellApplication;
  inherit (cymenixos)
    adapter
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports.flavors.session) desktop;
  control_protocol = "hyprland_socket";
in
adapter {
  port = desktop.night_light;
  name = "hyprsunset";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "desktop"
    "home"
  ];
  settings = structure "hyprsunset" {
    package = field type.derivation { default = packages.hyprsunset; };
    client = field type.derivation { default = packages.hyprland; };
  };
  implementation =
    { node, settings, ... }:
    let
      inherit (settings) package client;
      control = "${client}/bin/hyprctl";
      program =
        name: text: "${writeShellApplication { inherit name text; }}/bin/${name}";
      temperature_program = program "night-light-temperature" ''
        ${control} hyprsunset temperature "$1"
      '';
      identity_program = program "night-light-identity" ''
        ${control} hyprsunset identity
      '';
      brightness_program = program "night-light-brightness" ''
        ${control} hyprsunset gamma "$1"
      '';
      level_pattern = "^[[:space:]]*[0-9]";
      status_program = program "night-light-status" ''
        level="$(${control} hyprsunset gamma)"
        grep="${gnugrep}/bin/grep"
        if ! "$grep" --quiet --extended-regexp '${level_pattern}' <<< "$level"; then
          exit 1
        fi
      '';
      service = {
        name = "hyprsunset";
        invocation = process.invocation "${package}/bin/hyprsunset" [
          "--identity"
        ];
      };
    in
    {
      interface = {
        inherit (node) temperature brightness;
        commands = {
          temperature = temperature_program;
          identity = identity_program;
          brightness = brightness_program;
          status = status_program;
        };
        realization = {
          desktop = [ { control_protocols = [ control_protocol ]; } ];
          home = [
            {
              programs = [ package ];
              session.services.graphical_session = [ service ];
            }
          ];
        };
      };
    };
}

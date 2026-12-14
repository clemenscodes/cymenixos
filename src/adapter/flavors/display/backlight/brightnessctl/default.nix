{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (packages) writeShellApplication;
  inherit (structure) field;
  program =
    package: name: text:
    let
      application = writeShellApplication {
        inherit name text;
        runtimeInputs = [ package ];
      };
    in
    "${application}/bin/${name}";
  level_text = ''
    backlight_line="$(brightnessctl --class=backlight --machine-readable info)"
    IFS=, read -r device class _ percent _ <<< "$backlight_line"
    if [ "$class" != backlight ]; then
      echo "error: backlight-level: no backlight" >&2
      exit 1
    fi
    printf '%s %s\n' "$device" "''${percent%\%}"
  '';
  commands =
    package:
    let
      level = program package "backlight-level" level_text;
    in
    {
      inherit level;
      setting = program package "backlight-setting" ''
        brightnessctl --class=backlight --quiet set "$1%"
        exec ${level}
      '';
      dimming = program package "backlight-dimming" ''
        brightnessctl --class=backlight --quiet --save set "$1%-"
      '';
      restoration = program package "backlight-restoration" ''
        brightnessctl --class=backlight --quiet --restore
      '';
    };
in
adapter {
  port = ports.flavors.display.backlight;
  name = "brightnessctl";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "devices"
    "root"
  ];
  required_realizations = [ "root" ];
  settings = structure "brightnessctl" {
    package = field type.derivation { default = packages.brightnessctl; };
  };
  implementation =
    { settings, ... }:
    let
      inherit (settings) package;
    in
    {
      interface = {
        commands = commands package;
        realization = {
          devices = [ { rules.derivations = [ package ]; } ];
          root = [ { programs = [ package ]; } ];
        };
      };
    };
}

{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos)
    filling
    type
    ;
  inherit (cymenixos.tree.ports.flavors.session.desktop) night_light;
  marker_name = marker: marker.name;
  errors =
    structure_type: value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = structure_type;
        inherit value;
      }
    );
  commands = {
    temperature = "/bin/night-light-temperature";
    identity = "/bin/night-light-identity";
    brightness = "/bin/night-light-brightness";
    status = "/bin/night-light-status";
  };
  range = {
    temperature = {
      minimum = 2500;
      maximum = 6500;
      warmth = 3400;
      increment = 250;
    };
    brightness.increment = 5;
  };
in
[
  {
    name = "the night light of a flavor is an option";
    outcome = night_light.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the adapter of the night light needs an activation";
    outcome = night_light.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the night light is a role of an account";
    outcome = map marker_name night_light.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the night light has no entries and reads no other port";
    outcome = {
      inherit (night_light) entry dependencies;
    };
    expectation = {
      entry = null;
      dependencies = { };
    };
  }
  {
    name = "the night light needs no setting of the port";
    outcome = errors night_light.settings { };
    expectation = [ ];
  }
  {
    name = "the night light moves from 1000 to 20000 Kelvin and starts warm at 6000 by default";
    outcome = filling {
      type = night_light.settings;
      value = { };
    };
    expectation = {
      temperature = {
        minimum = 1000;
        maximum = 20000;
        warmth = 6000;
        increment = 100;
      };
      brightness.increment = 1;
    };
  }
  {
    name = "a temperature of the night light is a number of Kelvin, never a text";
    outcome = errors night_light.settings { temperature.warmth = "warm"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting of the night light is unknown";
    outcome = errors night_light.settings { color = "red"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of the night light states its range and its commands";
    outcome = errors night_light.interface (range // { inherit commands; });
    expectation = [ ];
  }
  {
    name = "the night light offers a temperature, an identity, a brightness and a status";
    outcome = attrNames night_light.interface.fields.commands.type.fields;
    expectation = [
      "brightness"
      "identity"
      "status"
      "temperature"
    ];
  }
  {
    name = "the interface of the night light without its commands misses a field";
    outcome = errors night_light.interface range;
    expectation = [ "field_absence" ];
  }
]

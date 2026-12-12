{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  keyboards = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) keyboards.markers;
  commands = keyboards.interface.fields.commands.type;
  profiles = commands.fields.profiles.type;
in
[
  {
    name = "the keyboards are a list of adapters of the machine, optional, at an activation";
    outcome = {
      cost = keyboards.adapter_cost.name;
      presence = keyboards.presence.name;
      markers = marker_names;
      cardinality = keyboards.adapters.name;
      inherit (keyboards) entry;
    };
    expectation = {
      cost = "activation";
      presence = "option";
      markers = [ "authority.machine" ];
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "the keyboards offer the commands that list their profiles and switch between them";
    outcome = {
      commands = attrNames commands.fields;
      profiles = attrNames profiles.fields;
    };
    expectation = {
      commands = [ "profiles" ];
      profiles = [
        "backward_switch"
        "forward_switch"
        "listing"
      ];
    };
  }
]

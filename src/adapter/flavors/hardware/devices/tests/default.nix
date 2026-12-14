{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) filling type;
  devices = import ../. { inherit cymenixos; };
  marker_names = map (marker: marker.name) devices.markers;
  rules = filling {
    type = cymenixos.linux.structures.channels.devices;
    value = { };
  };
  error_variants =
    structure: value:
    map (error: error.variant) (
      type.errors {
        type = structure;
        inherit value;
      }
    );
in
[
  {
    name = "the devices of a flavor cost a reboot to change";
    outcome = devices.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the devices of a flavor are an option a flavor may leave out";
    outcome = devices.adapters.name;
    expectation = "optional";
  }
  {
    name = "the devices of a flavor belong to the authority of the machine";
    outcome = marker_names;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the devices of a flavor are one concept and have no entries";
    outcome = devices.entry;
    expectation = null;
  }
  {
    name = "the devices receive rules, the access the grants give and the kinds of peripherals";
    outcome = attrNames cymenixos.linux.structures.channels.devices.fields;
    expectation = [
      "access"
      "kinds"
      "rules"
    ];
  }
  {
    name = "the rules of the devices are derivations and files";
    outcome = attrNames cymenixos.linux.structures.channels.devices.fields.rules.type.fields;
    expectation = [
      "derivations"
      "files"
    ];
  }
  {
    name = "the devices receive no rule and no access by default";
    outcome = rules;
    expectation = {
      access = [ ];
      kinds = [ ];
      rules = {
        derivations = [ ];
        files = [ ];
      };
    };
  }
  {
    name = "a rule file that is a number instead of a path is refused";
    outcome = error_variants cymenixos.linux.structures.channels.devices {
      rules.files = [ 1 ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a rule that the devices do not declare is refused";
    outcome = error_variants cymenixos.linux.structures.channels.devices {
      rules.scripts = [ ];
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "a value in the interface of the devices is refused";
    outcome = error_variants devices.interface { rescan = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a setting that the port of the devices does not declare is refused";
    outcome = error_variants devices.settings { unknown = true; };
    expectation = [ "field_excess" ];
  }
]

{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  interfaces = import ../. { inherit cymenixos; };
  arguments = value: {
    type = interfaces.settings;
    inherit value;
    path = [
      "system"
      "hardware"
      "network_interfaces"
      "wired"
    ];
  };
  variants = value: map (entry: entry.variant) (type.errors (arguments value));
  specification_descriptions =
    value:
    let
      specification_errors = type.specification_errors (arguments value);
    in
    map cymenixos.error.description specification_errors;
  address = "3c:7c:3f:1a:2b:4d";
in
[
  {
    name = "an interface is an entry of the machine that it may leave out";
    outcome = {
      inherit (interfaces) entry;
      adapters = interfaces.adapters.name;
      cost = interfaces.adapter_cost.name;
      markers = map (marker: marker.name) interfaces.markers;
    };
    expectation = {
      entry = "interface";
      adapters = "multiple";
      cost = "reboot";
      markers = [ cymenixos.authority.machine_marker.name ];
    };
  }
  {
    name = "an interface wakes the machine on no event unless it states one";
    outcome = filling {
      type = interfaces.settings;
      value.hardware_address = address;
    };
    expectation = {
      hardware_address = address;
      wake = [ ];
    };
  }
  {
    name = "an interface that wakes the machine on a magic packet conforms";
    outcome = {
      variants = variants {
        hardware_address = address;
        wake = [ "magic_packet" ];
      };
      specification = specification_descriptions {
        hardware_address = "3C:7C:3F:1A:2B:4D";
        wake = [ "magic_packet" ];
      };
    };
    expectation = {
      variants = [ ];
      specification = [ ];
    };
  }
  {
    name = "a wake that is no event of an interface is a type mismatch";
    outcome = variants {
      hardware_address = address;
      wake = [ "keyboard" ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an interface without its hardware address misses a field";
    outcome = variants { wake = [ "magic_packet" ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a hardware address that is no six bytes is an error at its field";
    outcome = specification_descriptions { hardware_address = "3c:7c:3f"; };
    expectation = [
      (
        "system.hardware.network_interfaces.wired.hardware_address: expected "
        + "a hardware address of six bytes in hexadecimal, separated by "
        + "colons, found 3c:7c:3f"
      )
    ];
  }
  {
    name = "a change of the wake of an interface costs an activation";
    outcome = interfaces.settings.fields.wake.cost.name;
    expectation = "activation";
  }
]

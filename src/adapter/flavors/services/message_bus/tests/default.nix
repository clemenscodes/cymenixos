{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) process type;
  message_bus = import ../. { inherit cymenixos; };
  marker_name = marker: marker.name;
  errors =
    stated_type: value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = stated_type;
        inherit value;
      }
    );
  provider = {
    type = "derivation";
    outPath = "/provider";
  };
in
[
  {
    name = "the message bus of a flavor is an option";
    outcome = message_bus.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the message bus needs a reboot";
    outcome = message_bus.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the message bus belongs to the machine";
    outcome = map marker_name message_bus.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a setting of the port of the message bus is unknown";
    outcome = errors message_bus.settings { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the message bus receives the derivations of its providers";
    outcome = errors cymenixos.linux.structures.channels.bus {
      providers = [ provider ];
    };
    expectation = [ ];
  }
  {
    name = "a provider of the message bus that is no derivation is a mismatch";
    outcome = errors cymenixos.linux.structures.channels.bus {
      providers = [ "/provider" ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "work for the message bus without its providers conforms";
    outcome = errors cymenixos.linux.structures.channels.bus { };
    expectation = [ ];
  }
  {
    name = "the message bus receives a session service by its name and its invocation";
    outcome = errors cymenixos.linux.structures.channels.bus {
      session.services = [
        {
          name = "org.freedesktop.Notifications";
          invocation = process.invocation "/swaync/bin/swaync" [ ];
        }
      ];
    };
    expectation = [ ];
  }
  {
    name =
      "the message bus offers the activation, the socket, the variables"
      + " and a private bus of the session";
    outcome = attrNames message_bus.interface.fields.session.type.fields;
    expectation = [
      "activation"
      "private_bus"
      "socket"
      "variables"
    ];
  }
  {
    name = "a session of the bus whose variables are no map of texts is a mismatch";
    outcome = errors message_bus.interface {
      session = {
        activation = process.invocation "/bus/bin/activation" [ ];
        socket = "bus";
        variables = [ "DBUS_SESSION_BUS_ADDRESS" ];
        private_bus = process.invocation "/bus/bin/private-session-bus" [ ];
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a session service without its invocation misses a field";
    outcome = errors cymenixos.linux.structures.channels.bus {
      session.services = [ { name = "org.freedesktop.Notifications"; } ];
    };
    expectation = [ "field_absence" ];
  }
]

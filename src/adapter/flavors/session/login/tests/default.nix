{ core }:
let
  inherit (builtins) attrNames;
  inherit (core.module_system) filling type;
  login = import ../. { inherit core; };
  marker_name = marker: marker.name;
  variants =
    structure: value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = structure;
        inherit value;
      }
    );
  errors = variants login.settings;
  interface_errors = variants login.interface;
  actions = {
    lock = "/store/session-lock";
    suspension = "/store/session-suspension";
    shutdown = "/store/session-shutdown";
    restart = "/store/session-restart";
  };
in
[
  {
    name = "the login of a flavor is an option";
    outcome = login.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the login needs a reboot";
    outcome = login.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the login belongs to the machine";
    outcome = map marker_name login.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the login offers the first terminal by default";
    outcome =
      (filling {
        type = login.settings;
        value = { };
      }).terminals;
    expectation = [ "tty1" ];
  }
  {
    name = "a list of terminals conforms";
    outcome = errors {
      terminals = [
        "tty1"
        "ttyS0"
      ];
    };
    expectation = [ ];
  }
  {
    name = "a terminal that is no text is a mismatch";
    outcome = errors { terminals = [ 1 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "terminals that are no list are a mismatch";
    outcome = errors { terminals = "tty1"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting of the login that is unknown is an error";
    outcome = errors { speed = 9600; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of the login states the actions of a session";
    outcome = attrNames login.interface.fields.actions.type.element.fields;
    expectation = [
      "lock"
      "restart"
      "shutdown"
      "suspension"
    ];
  }
  {
    name = "a login states no actions by default";
    outcome =
      (filling {
        type = login.interface;
        value = { };
      }).actions;
    expectation = null;
  }
  {
    name = "a login knows no active session by default";
    outcome =
      (filling {
        type = login.interface;
        value = { };
      }).presence;
    expectation = null;
  }
  {
    name = "a login that knows the active session names the marker of its devices";
    outcome = interface_errors { presence.device_marker = "uaccess"; };
    expectation = [ ];
  }
  {
    name = "a presence without the marker of its devices misses a field";
    outcome = interface_errors { presence = { }; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a login with every action conforms";
    outcome = interface_errors { inherit actions; };
    expectation = [ ];
  }
  {
    name = "a login without its action of the lock misses a field";
    outcome = interface_errors {
      actions = removeAttrs actions [ "lock" ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "an action that is no path of a program is a mismatch";
    outcome = interface_errors {
      actions = actions // {
        restart = 1;
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an action the login does not know is an error";
    outcome = interface_errors {
      actions = actions // {
        hibernation = "/store/hibernation";
      };
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "a login creates no runtime directory unless it states so";
    outcome =
      (filling {
        type = login.interface;
        value = { };
      }).runtime_directories;
    expectation = "omission";
  }
  {
    name = "a login that creates the runtime directories conforms";
    outcome = interface_errors { runtime_directories = "creation"; };
    expectation = [ ];
  }
  {
    name = "a runtime directory that a login lends is no state";
    outcome = interface_errors { runtime_directories = "loan"; };
    expectation = [ "type_mismatch" ];
  }
]

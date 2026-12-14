{ cymenixos, ... }:
let
  inherit (builtins)
    head
    match
    removeAttrs
    ;
  inherit (cymenixos)
    filling
    type
    ;
  hyprland = cymenixos.tree.nodes."flavors/display/sessions".adapters.hyprland;
  fill =
    value:
    filling {
      type = hyprland.settings;
      inherit value;
    };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = hyprland.settings;
        inherit value;
      }
    );
  realization =
    value:
    (hyprland.implementation {
      node = { };
      settings = fill value;
    }).interface.realization;
  root_work = value: head (realization value).root;
  portals = value: head (realization value).portals;
  default_outcome = hyprland.implementation {
    node = { };
    settings = fill { };
  };
  interface = removeAttrs default_outcome.interface [ "realization" ];
  backend_name = backend: {
    inherit (backend) name desktop interfaces;
    package = program_prefix backend.package;
  };
  program_prefix = program: head (match "([a-z]+)-.*" program.name);
  wrapper = head (root_work { }).privileged_programs;
  wrapper_pattern = "/nix/store/[a-z0-9]+-capability-wrapper-Hyprland";
  session_text = (head (root_work { }).programs).text;
  stated_command = "/usr/bin/Hyprland";
  stated_value.command = stated_command;
  stated_outcome = hyprland.implementation {
    node = { };
    settings = fill stated_value;
  };
  stated_session_text = (head (root_work stated_value).programs).text;
in
[
  {
    name = "the session starts the wrapper below /usr/bin through the watchdog of Hyprland";
    outcome =
      match ".*\nExec=/usr/bin/start-hyprland --no-nixgl --path /usr/bin/Hyprland\n.*" session_text
      != null;
    expectation = true;
  }
  {
    name = "Hyprland offers its applications, the root and the portals of the interface linux";
    outcome = hyprland.realizations;
    expectation = [
      "applications"
      "root"
      "portals"
    ];
  }
  {
    name = "Hyprland installs its session, itself and XWayland, and no lock of the screen";
    outcome = map program_prefix (root_work { }).programs;
    expectation = [
      "hyprland"
      "hyprland"
      "xwayland"
    ];
  }
  {
    name = "Hyprland runs as a wrapper that may raise its priority";
    outcome = {
      inherit (wrapper) path mode capabilities;
      source = match wrapper_pattern wrapper.source != null;
    };
    expectation = {
      path = "/usr/bin/Hyprland";
      mode = "0755";
      capabilities = "cap_sys_nice+ep";
      source = true;
    };
  }
  {
    name = "a package of Hyprland that is no derivation is a mismatch";
    outcome = errors { package = "hyprland"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the lock of the screen is no setting of Hyprland but of its own role";
    outcome = errors { screen_lock = null; };
    expectation = [ "field_excess" ];
  }
  {
    name = "Hyprland offers the command of its start, and Linux its desktop entry beside it";
    outcome = {
      inherit (interface) start;
      naming = (realization { }).applications;
    };
    expectation =
      let
        command = "/usr/bin/start-hyprland --no-nixgl --path /usr/bin/Hyprland";
      in
      {
        start = { inherit command; };
        naming = {
          inherit command;
          desktop_entry = "hyprland.desktop";
        };
      };
  }
  {
    name = "a stated command starts the session in its entry and in its interface";
    outcome = {
      entry = match ".*\nExec=/usr/bin/Hyprland\n.*" stated_session_text;
      inherit (stated_outcome.interface.start) command;
    };
    expectation = {
      entry = [ ];
      command = stated_command;
    };
  }
  {
    name = "the interface of Hyprland conforms to the port of the sessions";
    outcome = type.errors {
      type = hyprland.port.interface;
      value = interface;
    };
    expectation = [ ];
  }
  {
    name = "Hyprland offers its backend of the portals for its desktop";
    outcome = map backend_name (portals { }).backends;
    expectation = [
      {
        name = "hyprland";
        desktop = "hyprland";
        interfaces = [ ];
        package = "xdg";
      }
    ];
  }
  {
    name = "Hyprland without a backend of the portals offers none";
    outcome = (portals { portal = null; }).backends;
    expectation = [ ];
  }
  {
    name = "the backend Hyprland offers conforms to the channel of the portals";
    outcome = type.errors {
      type = cymenixos.linux.structures.channels.portals;
      value = portals { };
    };
    expectation = [ ];
  }
  {
    name = "Hyprland hands the root the directories of the sockets of X11 for every account";
    outcome = (root_work { }).directories;
    expectation = [
      {
        path = "/tmp/.X11-unix";
        mode = "1777";
      }
      {
        path = "/tmp/.ICE-unix";
        mode = "1777";
      }
    ];
  }
  {
    name = "the root work of Hyprland conforms to the channel of the root";
    outcome = type.errors {
      type = cymenixos.linux.structures.generation.activation_work;
      value = root_work { };
    };
    expectation = [ ];
  }
]

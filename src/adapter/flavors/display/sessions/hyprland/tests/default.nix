{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    head
    match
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
  contributions =
    value:
    let
      outcome = hyprland.implementation {
        node = { };
        settings = fill value;
      };
    in
    map (contribution: contribution.value) outcome.contributions;
  implementation_contributions =
    value:
    (hyprland.implementation {
      node = { };
      settings = fill value;
    }).contributions;
  receivers =
    let
      outcome = hyprland.implementation {
        node = { };
        settings = fill { };
      };
    in
    map (contribution: contribution.receiver.key) outcome.contributions;
  hierarchy = value: head (contributions value);
  portals = value: elemAt (contributions value) 1;
  default_outcome = hyprland.implementation {
    node = { };
    settings = fill { };
  };
  inherit (default_outcome) interface;
  backend_name = backend: {
    inherit (backend) name desktop interfaces;
    package = program_prefix backend.package;
  };
  program_prefix = program: head (match "([a-z]+)-.*" program.name);
  wrapper = head (hierarchy { }).privileged_programs;
  wrapper_pattern = "/nix/store/[a-z0-9]+-capability-wrapper-Hyprland";
  session_text = (head (hierarchy { }).programs).text;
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
    name = "Hyprland contributes to the hierarchy and to the portals";
    outcome = receivers;
    expectation = [
      "flavors.(flavor).base.hierarchy"
      "flavors.(flavor).display.portals"
    ];
  }
  {
    name = "Hyprland installs its session, itself and XWayland, and no lock of the screen";
    outcome = map program_prefix (hierarchy { }).programs;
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
    name = "Hyprland offers the desktop entry and the command of its start";
    outcome = interface.start;
    expectation = {
      desktop_entry = "hyprland.desktop";
      command = "/usr/bin/start-hyprland --no-nixgl --path /usr/bin/Hyprland";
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
    name = "Hyprland contributes its backend of the portals for its desktop";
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
    name = "Hyprland without a backend of the portals contributes none";
    outcome = (portals { portal = null; }).backends;
    expectation = [ ];
  }
  {
    name = "the backend Hyprland contributes conforms to the reception of the portals";
    outcome = type.errors {
      type =
        (elemAt (implementation_contributions { }) 1).receiver.reception.structure;
      value = portals { };
    };
    expectation = [ ];
  }
]

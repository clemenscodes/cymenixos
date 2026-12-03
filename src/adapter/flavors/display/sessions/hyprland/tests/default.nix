{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    head
    length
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
  receivers =
    let
      outcome = hyprland.implementation {
        node = { };
        settings = fill { };
      };
    in
    map (contribution: contribution.receiver.key) outcome.contributions;
  hierarchy = value: head (contributions value);
  stack = value: elemAt (contributions value) 1;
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
    name = "Hyprland locks the screen with Hyprlock by default";
    outcome = (fill { }).screen_lock.meta.mainProgram;
    expectation = "hyprlock";
  }
  {
    name = "Hyprland contributes to the hierarchy and to the stack";
    outcome = receivers;
    expectation = [
      "flavors.(flavor).base.hierarchy"
      "flavors.(flavor).security.authentication.stack"
    ];
  }
  {
    name = "Hyprland installs its session, itself, XWayland and its lock";
    outcome = map program_prefix (hierarchy { }).programs;
    expectation = [
      "hyprland"
      "hyprland"
      "xwayland"
      "hyprlock"
    ];
  }
  {
    name = "Hyprland without a lock installs its session, itself and XWayland only";
    outcome = map program_prefix (hierarchy { screen_lock = null; }).programs;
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
    name = "Hyprland registers its lock alone in the stack";
    outcome = (stack { }).services;
    expectation = [
      {
        name = "hyprlock";
        session = null;
      }
    ];
  }
  {
    name = "Hyprland without a lock registers no service of a lock";
    outcome = length (stack { screen_lock = null; }).services;
    expectation = 0;
  }
  {
    name = "a package of Hyprland that is no derivation is a mismatch";
    outcome = errors { package = "hyprland"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "no lock of the screen conforms as a setting of Hyprland";
    outcome = errors { screen_lock = null; };
    expectation = [ ];
  }
]

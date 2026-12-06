{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    filter
    fromJSON
    head
    match
    toJSON
    ;
  inherit (cymenixos)
    filling
    type
    ;
  lib = {
    boolToString = condition: if condition then "true" else "false";
    optionalAttrs = condition: set: if condition then set else { };
  };
  sddm_package = {
    type = "derivation";
    override = _: "/sddm";
    unwrapped = "/sddm-unwrapped";
  };
  packages = {
    inherit lib;
    coreutils = "/coreutils";
    formats.ini = _: {
      generate = _: toJSON;
    };
    kdePackages.sddm = sddm_package;
    weston = "/weston";
    xorg.xorgserver = "/xorg-server";
  };
  sddm = import ../. {
    cymenixos = cymenixos // {
      inherit packages;
    };
  };
  fill =
    value:
    filling {
      type = sddm.settings;
      inherit value;
    };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = sddm.settings;
        inherit value;
      }
    );
  login_actions = {
    lock = "/session-lock";
    suspension = "/session-suspension";
    shutdown = "/session-shutdown";
    restart = "/session-restart";
    hibernation = "/session-hibernation";
    logout = "/session-logout";
  };
  node.automatic_login = null;
  yielded =
    actions: stated_node: value:
    sddm.implementation {
      node = stated_node;
      settings = fill value;
      dependencies = {
        login = { inherit actions; };
        userland.shell.refusal = "/usr/bin/nologin";
        locale = {
          language_tag = "de_DE.UTF-8";
          archive = "/usr/lib/locale/locale-archive";
        };
      };
    };
  outcome = yielded login_actions node;
  action_errors = (yielded null node { }).errors;
  receiver_key = contribution: contribution.receiver.key;
  receivers = map receiver_key (outcome { }).contributions;
  outcome_value =
    stated_outcome: key:
    let
      keyed = contribution: receiver_key contribution == key;
      matching = filter keyed stated_outcome.contributions;
    in
    (head matching).value;
  contribution_value = value: outcome_value (outcome value);
  hierarchy_key = "flavors.(flavor).base.hierarchy";
  hierarchy = value: contribution_value value hierarchy_key;
  configuration_files = value: (hierarchy value).configuration_files;
  configuration_text = value: (head (configuration_files value)).source;
  configuration = value: fromJSON (configuration_text value);
  compositor_pattern = "/weston/bin/weston --shell=kiosk --config=.*";
  compositor_command = (configuration wayland_login).Wayland.CompositorCommand;
  wayland_login = {
    server = "wayland";
    pixel_density = "high_density";
  };
  login_node.automatic_login = {
    account = "alice";
    session = {
      desktop_entry = "hyprland.desktop";
      command = "/usr/bin/Hyprland";
    };
    repetition = "repeated_login";
  };
  login_outcome = yielded login_actions login_node wayland_login;
  login_hierarchy = outcome_value login_outcome hierarchy_key;
  login_configuration = fromJSON (head login_hierarchy.configuration_files)
    .source;
  x11_login.server = "x11";
  service_key = "flavors.(flavor).startup.init";
  stack_key = "flavors.(flavor).security.authentication.stack";
  service_names =
    value:
    map (service: service.name) (contribution_value value service_key).services;
  stack_services = (contribution_value { } stack_key).services;
  service_name = service: service.name;
  stack_service_names = map service_name stack_services;
  service_admission = service: {
    inherit (service) name;
    admission = service.admission or { };
  };
  stack_admissions = map service_admission stack_services;
in
[
  {
    name = "SDDM serves Wayland at the normal density by default";
    outcome = {
      inherit (fill { }) server pixel_density;
    };
    expectation = {
      server = "wayland";
      pixel_density = "normal_density";
    };
  }
  {
    name = "SDDM offers a United States keyboard to its greeter by default";
    outcome = (fill { }).keyboard;
    expectation = {
      layout = "us";
      model = "pc104";
      variant = "";
      options = "terminate:ctrl_alt_bksp";
    };
  }
  {
    name = "SDDM contributes to the init, the bus, the stack and the hierarchy";
    outcome = receivers;
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).services.message_bus"
      "flavors.(flavor).security.authentication.stack"
      hierarchy_key
    ];
  }
  {
    name = "SDDM runs as one service of the init";
    outcome = service_names { };
    expectation = [ "sddm" ];
  }
  {
    name =
      "SDDM registers the service of its login, its greeter and its"
      + " automatic login";
    outcome = stack_service_names;
    expectation = [
      "sddm"
      "sddm-greeter"
      "sddm-autologin"
    ];
  }
  {
    name = "the greeter admits sddm alone and the automatic login every account";
    outcome = stack_admissions;
    expectation = [
      {
        name = "sddm";
        admission = { };
      }
      {
        name = "sddm-greeter";
        admission = {
          rule = "passage";
          accounts = [ "sddm" ];
        };
      }
      {
        name = "sddm-autologin";
        admission.rule = "passage";
      }
    ];
  }
  {
    name = "SDDM keeps a home and an account of its own";
    outcome = (hierarchy { }).service_accounts;
    expectation = [
      {
        name = "sddm";
        home = "/var/lib/sddm";
      }
    ];
  }
  {
    name = "SDDM creates its state directory in a step of the transition";
    outcome = map (step: step.name) (hierarchy { }).steps.transition;
    expectation = [ "sddm_state" ];
  }
  {
    name = "the configuration of SDDM for X11 has the sessions of X11";
    outcome = (configuration x11_login).X11;
    expectation = {
      EnableHiDPI = "false";
      ServerPath = "/xorg-server/bin/X";
      SessionDir = "/usr/share/xsessions";
    };
  }
  {
    name = "the configuration of SDDM for Wayland has the sessions of Wayland";
    outcome = (configuration wayland_login).Wayland.SessionDir;
    expectation = "/usr/share/wayland-sessions";
  }
  {
    name = "the high density of the pixels reaches the section of the server";
    outcome = (configuration wayland_login).Wayland.EnableHiDPI;
    expectation = "true";
  }
  {
    name = "a server for X11 leaves the section of Wayland out";
    outcome = attrNames (configuration x11_login);
    expectation = [
      "General"
      "Theme"
      "Users"
      "X11"
    ];
  }
  {
    name = "an automatic login states its account, its desktop entry and its repetition";
    outcome = login_configuration.Autologin;
    expectation = {
      User = "alice";
      Session = "hyprland.desktop";
      Relogin = "true";
    };
  }
  {
    name = "SDDM without an automatic login states none";
    outcome = (configuration { }) ? Autologin;
    expectation = false;
  }
  {
    name = "the compositor of the greeter on Wayland is a kiosk of Weston";
    outcome = match compositor_pattern compositor_command != null;
    expectation = true;
  }
  {
    name = "a server that is neither X11 nor Wayland is a mismatch";
    outcome = errors { server = "mir"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the automatic login is no setting of SDDM but of its port";
    outcome = errors { automatic_login.account = "alice"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "SDDM depends on the login of its flavor";
    outcome = sddm.dependencies.login.port.key;
    expectation = "flavors.(flavor).session.login";
  }
  {
    name = "SDDM depends on the userland of its flavor";
    outcome = sddm.dependencies.userland.port.key;
    expectation = "flavors.(flavor).base.userland";
  }
  {
    name = "SDDM hides every account whose shell is the refusal of the userland";
    outcome = (configuration { }).Users.HideShells;
    expectation = "/usr/bin/nologin";
  }
  {
    name = "SDDM halts and reboots through the actions of the login";
    outcome = {
      inherit ((configuration { }).General) HaltCommand RebootCommand;
    };
    expectation = {
      HaltCommand = "/session-shutdown";
      RebootCommand = "/session-restart";
    };
  }
  {
    name = "a login without actions is an error at the adapter of SDDM";
    outcome = map (action_error: {
      inherit (action_error) variant path;
    }) action_errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "adapter" ];
      }
    ];
  }
  {
    name = "a login without actions leaves SDDM without contributions";
    outcome = (yielded null node { }) ? contributions;
    expectation = false;
  }
  {
    name = "a density of the pixels that is unknown is a mismatch";
    outcome = errors { pixel_density = "huge"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "SDDM runs its display server from the store, so the greeter lists no session of it";
    outcome = map (value: (hierarchy value).programs) [
      { }
      x11_login
    ];
    expectation = [
      [ "/sddm" ]
      [ "/sddm" ]
    ];
  }
  {
    name = "SDDM speaks the language of the locale of its flavor";
    outcome =
      let
        init = contribution_value { } "flavors.(flavor).startup.init";
      in
      (head init.services).invocation.environment;
    expectation = {
      LANG = "de_DE.UTF-8";
      LOCALE_ARCHIVE = "/usr/lib/locale/locale-archive";
    };
  }
]

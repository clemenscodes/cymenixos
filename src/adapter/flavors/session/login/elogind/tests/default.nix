{ core, platform }:
let
  inherit (builtins) elemAt head;
  inherit (core.module_system) filling type;
  packages = {
    elogind = "/elogind";
    shadow = "/shadow";
    util-linux = "/util-linux";
    writeText = _: text: text;
    writeShellApplication = application: "/${application.name}";
  };
  elogind = import ../. {
    inherit core packages platform;
    inherit (platform.tree) ports;
  };
  fill =
    value:
    filling {
      type = elogind.settings;
      inherit value;
    };
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = elogind.settings;
        inherit value;
      }
    );
  yielded =
    terminals: value:
    elogind.implementation {
      node = { inherit terminals; };
      settings = fill value;
    };
  contributions = value: (yielded [ "ttyS0" ] value).contributions;
  receiver_key = contribution: contribution.receiver.key;
  contribution_value =
    position: value: (elemAt (contributions value) position).value;
  hierarchy = value: contribution_value 5 value;
  stack = contribution_value 3 { };
  stack_port = platform.tree.ports.flavors.security.authentication.stack;
  stack_arguments = {
    type = stack_port.reception.structure;
    value = stack;
  };
  configuration = value: (head (hierarchy value).configuration_files).source;
  service_name = service: service.name;
  argument_text = argument: argument.text;
  init_services = terminals: (head (yielded terminals { }).contributions).value;
  terminal_service = terminal: elemAt (init_services [ terminal ]).services 1;
  terminal_arguments =
    terminal: map argument_text (terminal_service terminal).invocation.arguments;
in
[
  {
    name = "elogind contributes to six receivers in the order of its needs";
    outcome = map receiver_key (contributions { });
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).services.message_bus"
      "flavors.(flavor).hardware.devices"
      "flavors.(flavor).security.authentication.stack"
      "flavors.(flavor).security.authorization"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "elogind runs as the service elogind";
    outcome =
      let
        service = head (contribution_value 0 { }).services;
      in
      {
        inherit (service) name;
        inherit (service.invocation) program;
      };
    expectation = {
      name = "elogind";
      program = "/elogind/libexec/elogind";
    };
  }
  {
    name = "elogind runs a login for every terminal after its own service";
    outcome =
      map service_name
        (init_services [
          "tty1"
          "ttyS0"
        ]).services;
    expectation = [
      "elogind"
      "getty-tty1"
      "getty-ttyS0"
    ];
  }
  {
    name = "a login of elogind starts agetty with the login program of shadow";
    outcome = {
      inherit ((terminal_service "tty1").invocation) program;
      arguments = terminal_arguments "tty1";
    };
    expectation = {
      program = "/util-linux/bin/agetty";
      arguments = [
        "--noclear"
        "--keep-baud"
        "--login-program"
        "/shadow/bin/login"
        "tty1"
        "115200,38400,9600"
        "linux"
      ];
    };
  }
  {
    name = "a serial terminal of elogind is a terminal of type vt100";
    outcome = elemAt (terminal_arguments "ttyS0") 6;
    expectation = "vt100";
  }
  {
    name = "no terminal leaves elogind with its own service alone";
    outcome = map service_name (init_services [ ]).services;
    expectation = [ "elogind" ];
  }
  {
    name = "elogind provides policies to the bus and to the authorization";
    outcome = [
      (contribution_value 1 { }).providers
      (contribution_value 4 { }).providers
    ];
    expectation = [
      [ "/elogind" ]
      [ "/elogind" ]
    ];
  }
  {
    name = "elogind hands its rules of devices to the manager of devices";
    outcome = (contribution_value 2 { }).rules.files;
    expectation = [
      "/elogind/lib/udev/rules.d/70-power-switch.rules"
      "/elogind/lib/udev/rules.d/71-seat.rules"
      "/elogind/lib/udev/rules.d/73-seat-late.rules"
    ];
  }
  {
    name = "elogind registers every login session as a participant of its kind";
    outcome = stack.participants;
    expectation = [
      {
        kind = "session_registration";
        kinds.session_registration = { };
      }
    ];
  }
  {
    name = "elogind registers the service login with an empty password accepted";
    outcome = stack.services;
    expectation = [
      {
        name = "login";
        empty_password = "acceptance";
        login_record = "retention";
      }
    ];
  }
  {
    name = "the contribution of elogind to the stack conforms to its reception";
    outcome =
      type.errors stack_arguments ++ type.specification_errors stack_arguments;
    expectation = [ ];
  }
  {
    name = "elogind states every action of a session as a program that hands over to loginctl";
    outcome = (yielded [ ] { }).interface.actions;
    expectation = {
      lock = "/session-lock/bin/session-lock";
      suspension = "/session-suspension/bin/session-suspension";
      shutdown = "/session-shutdown/bin/session-shutdown";
      restart = "/session-restart/bin/session-restart";
    };
  }
  {
    name = "elogind hands a device to the active session through the marker uaccess";
    outcome = (yielded [ ] { }).interface.presence;
    expectation.device_marker = "uaccess";
  }
  {
    name = "elogind creates the runtime directories of the accounts";
    outcome = (yielded [ ] { }).interface.runtime_directories;
    expectation = "creation";
  }
  {
    name = "elogind places no link of an action in the hierarchy";
    outcome = (hierarchy { }) ? links;
    expectation = false;
  }
  {
    name = "elogind suspends on the lid and ignores the lid on a dock";
    outcome = configuration { };
    expectation = ''
      [Login]
      HandleLidSwitch=suspend
      HandleLidSwitchDocked=ignore
      HandlePowerKey=poweroff
    '';
  }
  {
    name = "the actions of elogind reach the file of its configuration";
    outcome = configuration {
      actions = {
        lid_switch = {
          machine = "hibernation";
          dock = "lock";
        };
        power_key = "suspension_then_hibernation";
      };
    };
    expectation = ''
      [Login]
      HandleLidSwitch=hibernate
      HandleLidSwitchDocked=lock
      HandlePowerKey=suspend-then-hibernate
    '';
  }
  {
    name = "elogind places its configuration in the directory of its drop-ins";
    outcome = (head (hierarchy { }).configuration_files).path;
    expectation = "/etc/elogind/logind.conf.d/machine.conf";
  }
  {
    name = "elogind leaves the control groups to the hierarchy";
    outcome = (hierarchy { }).steps or { };
    expectation = { };
  }
  {
    name = "elogind installs itself in the hierarchy";
    outcome = (hierarchy { }).programs;
    expectation = [ "/elogind" ];
  }
  {
    name = "an action of elogind that it does not know is a mismatch";
    outcome = errors { actions.power_key = "explosion"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a known action of the dock conforms";
    outcome = errors { actions.lid_switch.dock = "hybrid_sleep"; };
    expectation = [ ];
  }
  {
    name = "a setting of elogind that is unknown is an error";
    outcome = errors { actions.sleep_key = "inaction"; };
    expectation = [ "field_excess" ];
  }
]

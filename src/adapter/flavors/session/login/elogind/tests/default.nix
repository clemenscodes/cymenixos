{ cymenixos, ... }:
let
  inherit (builtins) attrNames elemAt head;
  inherit (cymenixos)
    filling
    type
    ;
  packages = {
    elogind = "/elogind";
    shadow = "/shadow";
    util-linux = "/util-linux";
    writeText = _: text: text;
    writeShellApplication = application: "/${application.name}";
  };
  elogind = import ../. {
    cymenixos = cymenixos // {
      inherit packages;
    };
  };
  login = import ../.. { inherit cymenixos; };
  settings = filling {
    type = elogind.settings;
    value = { };
  };
  stated_actions =
    value:
    (filling {
      type = login.settings;
      value.actions = value;
    }).actions;
  yielded =
    terminals: value:
    elogind.implementation {
      inherit settings;
      node = {
        inherit terminals;
        actions = null;
      }
      // value;
    };
  contributions = value: (yielded [ "ttyS0" ] value).contributions;
  receiver_key = contribution: contribution.receiver.key;
  contribution_value =
    position: value: (elemAt (contributions value) position).value;
  hierarchy = value: contribution_value 5 value;
  stack = contribution_value 3 { };
  stack_port = cymenixos.tree.ports.flavors.security.authentication.stack;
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
    name = "elogind registers every login session as a participant of its kind with its module";
    outcome = stack.participants;
    expectation = [
      {
        kind = "session_registration";
        kinds.session_registration = { };
        module = "/elogind/lib/security/pam_elogind.so";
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
      hibernation = "/session-hibernation/bin/session-hibernation";
      logout = "/session-logout/bin/session-logout";
    };
  }
  {
    name = "elogind hands a device to the active session through the marker uaccess";
    outcome = (yielded [ ] { }).interface.presence.device_marker;
    expectation = "uaccess";
  }
  {
    name = "elogind names the program that prints the account of the active session";
    outcome = (yielded [ ] { }).interface.presence.account_program;
    expectation = "/active-account/bin/active-account";
  }
  {
    name = "elogind creates the runtime directories of the accounts";
    outcome = (yielded [ ] { }).interface.runtime_directories;
    expectation = "creation";
  }
  {
    name = "elogind manages the seats itself";
    outcome = (yielded [ ] { }).interface.seats;
    expectation = "management";
  }
  {
    name = "elogind places no link of an action in the hierarchy";
    outcome = (hierarchy { }) ? links;
    expectation = false;
  }
  {
    name = "elogind without actions states the actions elogind itself takes";
    outcome = configuration { };
    expectation = ''
      [Login]
      HandleLidSwitch=suspend
      HandleLidSwitchDocked=ignore
      HandlePowerKey=poweroff
      HandleSuspendKey=suspend
      HandleHibernateKey=hibernate
      HandleRebootKey=reboot
      IdleAction=ignore
      IdleActionSec=1800000ms
    '';
  }
  {
    name = "the actions of the login reach the file of the configuration of elogind";
    outcome = configuration {
      actions = stated_actions {
        lid_switch = {
          machine = "hibernation";
          dock = "lock";
        };
        keys = {
          power = "suspension_then_hibernation";
          suspension = "inaction";
          hibernation = "inaction";
          reboot = "inaction";
        };
        idle = {
          action = "lock";
          delay.milliseconds = 600000;
        };
      };
    };
    expectation = ''
      [Login]
      HandleLidSwitch=hibernate
      HandleLidSwitchDocked=lock
      HandlePowerKey=suspend-then-hibernate
      HandleSuspendKey=ignore
      HandleHibernateKey=ignore
      HandleRebootKey=ignore
      IdleAction=lock
      IdleActionSec=600000ms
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
    name = "the actions of the login are no setting of elogind, which states its package alone";
    outcome = attrNames elogind.settings.fields;
    expectation = [ "package" ];
  }
  {
    name = "elogind runs the package of the platform by default";
    outcome = settings.package;
    expectation = "/elogind";
  }
  {
    name = "a stated package of elogind runs its daemon";
    outcome =
      let
        stated = elogind.implementation {
          settings.package = "/other-elogind";
          node = {
            terminals = [ ];
            actions = null;
          };
        };
      in
      (head (head stated.contributions).value.services).invocation.program;
    expectation = "/other-elogind/libexec/elogind";
  }
]

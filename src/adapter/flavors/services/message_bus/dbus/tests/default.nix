{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    filter
    head
    isList
    length
    match
    readFile
    replaceStrings
    split
    tail
    ;
  stub_packages = {
    callPackage = _: _: "/session.conf";
    coreutils = "/coreutils";
    dbus = "/dbus";
    inherit (cymenixos.packages) lib;
    writeText = _: text: text;
    writeShellApplication = attributes: {
      inherit (attributes) name text;
      outPath = "/${attributes.name}";
    };
  };
  dbus = import ../. {
    cymenixos = cymenixos // {
      packages = stub_packages;
    };
  };
  init_key = "flavors.(flavor).startup.init";
  hierarchy_key = "flavors.(flavor).base.hierarchy";
  account_services_key = "flavors.(flavor).session.account_services";
  contributions =
    stated_contributions:
    (dbus.implementation {
      node = { };
      settings.machine_identifier = null;
      contributions = stated_contributions;
    }).contributions;
  identified =
    machine_identifier:
    dbus.implementation {
      node = { };
      settings = { inherit machine_identifier; };
      contributions = [ ];
    };
  identified_steps =
    machine_identifier:
    let
      hierarchy_presence = contribution: receiver_key contribution == hierarchy_key;
      identified_hierarchy = head (
        filter hierarchy_presence (identified machine_identifier).contributions
      );
    in
    identified_hierarchy.value.steps.transition;
  identifier_step =
    steps: head (filter (step: step.name == "machine_identifier") steps);
  identifier = "0bec7d5ba0adb28aa909e9876b1a0b1b";
  receiver_key = contribution: contribution.receiver.key;
  keyed_value =
    key: stated_contributions:
    let
      keyed = contribution: receiver_key contribution == key;
      matching = filter keyed (contributions stated_contributions);
    in
    (head matching).value;
  argument_text = argument: argument.text;
  service =
    provided_contributions:
    head (keyed_value init_key provided_contributions).services;
  arguments =
    provided_contributions:
    map argument_text (service provided_contributions).invocation.arguments;
  configuration_file =
    provided_contributions:
    let
      files = (keyed_value hierarchy_key provided_contributions).configuration_files;
      system_file = file: file.path == "/etc/dbus-1/system.conf";
    in
    head (filter system_file files);
  configuration =
    provided_contributions: (configuration_file provided_contributions).source;
  system_includes = "<includedir>/dbus/share/dbus-1/system.d</includedir>";
  provider_includes = "<includedir>/elogind/share/dbus-1/system.d</includedir>";
  provider_directory = "/elogind/share/dbus-1/system-services";
  provider_services = "<servicedir>${provider_directory}</servicedir>";
  configuration_header = "<!DOCTYPE busconfig.*";
  occurrences =
    pattern: text:
    let
      pieces = split pattern text;
    in
    length (filter isList pieces);
  hierarchy = keyed_value hierarchy_key [ ];
  step_name = step: step.name;
  provided = [ { providers = [ "/elogind" ]; } ];
  bluez_message = interface: member: {
    destination = "org.bluez";
    inherit interface member;
  };
  connection = bluez_message "org.bluez.Device1" "Connect";
  bluez = bluez_message null null;
  access = accounts: messages: { inherit accounts messages; };
  granted = [
    {
      access = [
        (access [ "alice" ] [ connection ])
        (access
          [
            "alice"
            "bob"
          ]
          [ bluez ]
        )
      ];
    }
  ];
  connection_attributes = concatStringsSep " " [
    ''send_destination="org.bluez"''
    ''send_interface="org.bluez.Device1"''
    ''send_member="Connect"''
  ];
  alice_policy = ''
    <policy user="alice">
        <allow ${connection_attributes}/>
        <allow send_destination="org.bluez"/>
      </policy>'';
  bob_policy = ''
    <policy user="bob">
        <allow send_destination="org.bluez"/>
      </policy>'';
in
[
  {
    name = "D-Bus contributes to the init, the account services and the hierarchy";
    outcome = map receiver_key (contributions [ ]);
    expectation = [
      init_key
      account_services_key
      hierarchy_key
    ];
  }
  {
    name = "D-Bus starts the session bus of every account from /etc/dbus-1";
    outcome =
      let
        session_bus = head (keyed_value account_services_key [ ]).services.login;
      in
      {
        inherit (session_bus) name;
        inherit (session_bus.invocation) program;
        arguments = map argument_text session_bus.invocation.arguments;
      };
    expectation = {
      name = "session_bus";
      program = "/dbus/bin/dbus-daemon";
      arguments = [
        "--config-file=/etc/dbus-1/session.conf"
        "--nofork"
        "--nopidfile"
        "--nosyslog"
      ];
    };
  }
  {
    name = "D-Bus runs its daemon in the foreground as the service dbus";
    outcome = {
      inherit (service [ ]) name;
      program = (service [ ]).invocation.program;
      flags = tail (arguments [ ]);
    };
    expectation = {
      name = "dbus";
      program = "/dbus/bin/dbus-daemon";
      flags = [
        "--nofork"
        "--nopidfile"
        "--nosyslog"
      ];
    };
  }
  {
    name = "the daemon of D-Bus reads its system configuration first, at its stable path";
    outcome = {
      argument = head (arguments [ ]);
      template = match configuration_header (configuration [ ]) != null;
    };
    expectation = {
      argument = "--config-file=/etc/dbus-1/system.conf";
      template = true;
    };
  }
  {
    name = "the system bus listens on its socket for its own user";
    outcome = [
      (occurrences "<listen>unix:path=/run/dbus/system_bus_socket</listen>" (
        configuration [ ]
      ))
      (occurrences "<user>messagebus</user>" (configuration [ ]))
    ];
    expectation = [
      1
      1
    ];
  }
  {
    name = "the system bus includes the policies of its own package";
    outcome = occurrences system_includes (configuration [ ]);
    expectation = 1;
  }
  {
    name = "a provider adds its policies, and the bus activates none of its services";
    outcome = [
      (occurrences provider_includes (configuration provided))
      (occurrences provider_services (configuration provided))
    ];
    expectation = [
      1
      0
    ];
  }
  {
    name = "the bus of the system names no directory of services, so it starts no service itself";
    outcome = occurrences "<servicedir>" (configuration [ ]);
    expectation = 0;
  }
  {
    name = "an access of the authorization is a policy of each of its accounts";
    outcome = [
      (occurrences alice_policy (configuration granted))
      (occurrences bob_policy (configuration granted))
    ];
    expectation = [
      1
      1
    ];
  }
  {
    name = "no access leaves the bus without a policy of an account";
    outcome = occurrences "<policy user=" (configuration [ ]);
    expectation = 0;
  }
  {
    name = "D-Bus keeps the account messagebus with its runtime directory";
    outcome = hierarchy.service_accounts;
    expectation = [
      {
        name = "messagebus";
        home = "/run/dbus";
      }
    ];
  }
  {
    name = "D-Bus links the machine identifier of its state to /etc/machine-id";
    outcome = hierarchy.links;
    expectation = [
      {
        path = "/var/lib/dbus/machine-id";
        target = "/etc/machine-id";
      }
    ];
  }
  {
    name = "D-Bus links the session configuration into /etc/dbus-1";
    outcome = head hierarchy.configuration_files;
    expectation = {
      path = "/etc/dbus-1/session.conf";
      source = "/session.conf";
    };
  }
  {
    name = "D-Bus creates its directory and identifier and reloads a running bus in the transition";
    outcome = map step_name hierarchy.steps.transition;
    expectation = [
      "bus_directory"
      "machine_identifier"
      "bus_reload"
    ];
  }
  {
    name = "the configuration of the bus is its template of foreign code, filled";
    outcome = configuration [ ];
    expectation =
      let
        template = readFile ../foreign_code/system.conf;
        directories = replaceStrings [ "@package@" ] [ "/dbus" ] (
          readFile ../foreign_code/directories.conf
        );
      in
      replaceStrings
        [ "@socket@" "@configuration@" ]
        [
          "/run/dbus/system_bus_socket"
          directories
        ]
        template;
  }
  {
    name = "D-Bus hands every variable of a session to the activation of the session bus";
    outcome =
      let
        inherit
          ((dbus.implementation {
            node = { };
            settings.machine_identifier = null;
            contributions = [ ];
          }).interface
          )
          activation
          ;
      in
      {
        inherit (activation) program;
        arguments = map argument_text activation.arguments;
      };
    expectation = {
      program = "/dbus/bin/dbus-update-activation-environment";
      arguments = [ "--all" ];
    };
  }
  {
    name = "D-Bus generates a machine identifier only where none is declared";
    outcome = map argument_text (identifier_step hierarchy.steps.transition)
    .invocation.arguments;
    expectation = [ "--ensure=/etc/machine-id" ];
  }
  {
    name = "a declared machine identifier is placed by every activation and outlasts every start";
    outcome =
      let
        step = identifier_step (identified_steps identifier);
      in
      {
        inherit (step) predecessors;
        program = step.invocation.program;
        arguments = map argument_text step.invocation.arguments;
      };
    expectation = {
      predecessors = [ "activation" ];
      program = "/coreutils/bin/install";
      arguments = [
        "--mode=0444"
        "${identifier}\n"
        "/etc/machine-id"
      ];
    };
  }
  {
    name = "a machine identifier that is no lower hexadecimal text of 32 digits is refused";
    outcome =
      map (stated_error: stated_error.variant)
        (identified "0BEC7D5B").errors;
    expectation = [ "type_mismatch" ];
  }
]

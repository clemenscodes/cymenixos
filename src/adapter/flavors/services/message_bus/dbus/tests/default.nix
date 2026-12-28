{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    elemAt
    filter
    fromJSON
    head
    isList
    length
    match
    readFile
    replaceStrings
    split
    tail
    toJSON
    ;
  stub_packages = {
    callPackage = _: arguments: "/session.conf+${arguments.service_directory}";
    coreutils = "/coreutils";
    dbus = "/dbus";
    gnugrep = "/gnugrep";
    inherit (cymenixos.packages) lib;
    linkFarm = _: toJSON;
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
  init_channel = "services";
  root_channel = "root";
  account_services_channel = "account_services";
  record = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
  received_value =
    bus_values:
    dbus.implementation {
      node = { };
      settings.machine_identifier = null;
      dependencies.realizations.bus = map record bus_values;
    };
  realization = bus_values: (received_value bus_values).interface.realization;
  identified =
    machine_identifier:
    dbus.implementation {
      node = { };
      settings = { inherit machine_identifier; };
      dependencies.realizations.bus = [ ];
    };
  identified_invocation =
    machine_identifier:
    let
      identified_root_work = head (identified machine_identifier)
        .interface.realization.root;
    in
    head identified_root_work.phases.transition;
  identifier = "0bec7d5ba0adb28aa909e9876b1a0b1b";
  keyed_value = channel: bus_values: head (realization bus_values).${channel};
  argument_text = argument: argument.text;
  service = bus_values: head (keyed_value init_channel bus_values).services;
  arguments =
    bus_values: map argument_text (service bus_values).invocation.arguments;
  configuration_file =
    bus_values:
    let
      files = (keyed_value root_channel bus_values).configuration_files;
      system_file = file: file.path == "/etc/dbus-1/system.conf";
    in
    head (filter system_file files);
  configuration = bus_values: (configuration_file bus_values).source;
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
  root_work = keyed_value root_channel [ ];
  session_service = name: environment: {
    inherit name;
    invocation = {
      program = "/swaync/bin/swaync";
      arguments = [
        {
          variant = "text";
          text = "--style";
        }
        {
          variant = "text";
          text = "a b";
        }
      ];
      inherit environment;
    };
  };
  notification_service = session_service "org.freedesktop.Notifications" { };
  session_work = services: {
    providers = [ ];
    access = [ ];
    session = { inherit services; };
  };
  session_source =
    bus_values:
    let
      files = (keyed_value root_channel bus_values).configuration_files;
      session_file = file: file.path == "/etc/dbus-1/session.conf";
    in
    (head (filter session_file files)).source;
  service_files =
    bus_values:
    fromJSON (elemAt (match "/session.conf[+](.*)" (session_source bus_values)) 0);
  error_variants =
    bus_values:
    map (stated_error: stated_error.variant) (received_value bus_values).errors;
  invocation_program = invocation: baseNameOf invocation.program;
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
    name = "D-Bus offers its realization in the channels services, account_services and root";
    outcome = attrNames (realization [ ]);
    expectation = [
      account_services_channel
      root_channel
      init_channel
    ];
  }
  {
    name = "D-Bus starts the session bus of every account from /etc/dbus-1";
    outcome =
      let
        session_bus = head (keyed_value account_services_channel [ ]).services.login;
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
    name = "D-Bus retains the account messagebus with its runtime directory";
    outcome = root_work.service_accounts;
    expectation = [
      {
        name = "messagebus";
        home = "/run/dbus";
      }
    ];
  }
  {
    name = "D-Bus links the machine identifier of its state to /etc/machine-id";
    outcome = root_work.links;
    expectation = [
      {
        path = "/var/lib/dbus/machine-id";
        target = "/etc/machine-id";
      }
    ];
  }
  {
    name = "D-Bus links the session configuration into /etc/dbus-1";
    outcome = head root_work.configuration_files;
    expectation = {
      path = "/etc/dbus-1/session.conf";
      source = "/session.conf+[]";
    };
  }
  {
    name = "a session service is a service file in the directory of the session bus";
    outcome = service_files [ (session_work [ notification_service ]) ];
    expectation = [
      {
        name = "org.freedesktop.Notifications.service";
        path = ''
          [D-BUS Service]
          Name=org.freedesktop.Notifications
          Exec=/swaync/bin/swaync --style 'a b'
        '';
      }
    ];
  }
  {
    name = "the same session service of two providers is one service file";
    outcome = map (file: file.name) (service_files [
      (session_work [ notification_service ])
      (session_work [ notification_service ])
    ]);
    expectation = [ "org.freedesktop.Notifications.service" ];
  }
  {
    name = "two different session services of one name collide";
    outcome = error_variants [
      (session_work [ notification_service ])
      (session_work [
        (session_service "org.freedesktop.Notifications" { A = "b"; })
      ])
    ];
    expectation = [
      "offer_collision"
      "type_mismatch"
    ];
  }
  {
    name = "a session service with an environment is refused, since D-Bus cannot state one";
    outcome = error_variants [
      (session_work [
        (session_service "org.freedesktop.Notifications" { A = "b"; })
      ])
    ];
    expectation = [ "type_mismatch" ];
  }
  {
    name =
      "D-Bus creates its directory and reloads its configuration before every other phase,"
      + " then writes its identifier";
    outcome = {
      preparation = map invocation_program root_work.phases.preparation;
      transition = map invocation_program root_work.phases.transition;
    };
    expectation = {
      preparation = [
        "mkdir"
        "bus-reload"
      ];
      transition = [ "dbus-uuidgen" ];
    };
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
        inherit ((received_value [ ]).interface.session) activation;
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
    name = "D-Bus names the socket of the session bus below the runtime directory and its address";
    outcome = {
      inherit ((received_value [ ]).interface.session) socket variables;
    };
    expectation = {
      socket = "bus";
      variables.DBUS_SESSION_BUS_ADDRESS = "unix:path=\${XDG_RUNTIME_DIR}/bus";
    };
  }
  {
    name = "D-Bus runs a command inside a private session bus through its own program";
    outcome =
      let
        inherit ((received_value [ ]).interface.session) private_bus;
      in
      {
        inherit (private_bus) program;
        arguments = map argument_text private_bus.arguments;
      };
    expectation = {
      program = "/private-session-bus/bin/private-session-bus";
      arguments = [ ];
    };
  }
  {
    name = "D-Bus hands the init the probe of a name on the bus of the system";
    outcome =
      let
        init_work = keyed_value init_channel [ ];
      in
      init_work.probes.bus_name.program;
    expectation = "/bus-name-presence/bin/bus-name-presence";
  }
  {
    name = "D-Bus generates a machine identifier only where none is declared";
    outcome = map argument_text (head root_work.phases.transition).arguments;
    expectation = [ "--ensure=/etc/machine-id" ];
  }
  {
    name = "a declared machine identifier is written by every activation and outlasts every start";
    outcome =
      let
        identifier_invocation = identified_invocation identifier;
      in
      {
        inherit (identifier_invocation) program;
        arguments = map argument_text identifier_invocation.arguments;
      };
    expectation = {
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

{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (builtins)
    attrNames
    baseNameOf
    elem
    elemAt
    filter
    head
    length
    isString
    match
    readFile
    split
    ;
  inherit (cymenixos) permission;
  rule_lines = split "\n" (readFile ../foreign_code/sunshine.rules);
  session_uinput_line =
    line: isString line && match ".*uinput.*uaccess.*" line != null;
  session_uinput_lines = filter session_uinput_line rule_lines;
  node_path = "flavors/network/remote/desktop";
  sunshine = cymenixos.tree.nodes.${node_path}.adapters.sunshine;
  account_program = "/active-account/bin/active-account";
  quiet = {
    graphics = { };
    region = { };
    secrets = fixture.secret_publications;
  };
  graphics_variables = {
    name = "GBM_BACKENDS_PATH";
    separator = ":";
    value = "/usr/lib/gbm";
  };
  library_variables = name: {
    name = "LD_LIBRARY_PATH";
    separator = ":";
    value = "/${name}/lib";
  };
  graphics.card.session_variables = [
    graphics_variables
    (library_variables "mesa")
  ];
  two_graphics = graphics // {
    second.session_variables = [ (library_variables "nvidia") ];
  };
  stated_region = code: {
    language = {
      inherit code;
      locale = "${code}_DE.UTF-8";
      tag = code;
    };
  };
  region_implementation =
    region: exception:
    text_sunshine.implementation {
      settings = {
        region = exception;
        web_interface = null;
        pairing = null;
      };
      dependencies = {
        login = session_login;
        inherit region;
        realizations.audio = audio_offers audio;
        graphics = { };
        secrets = fixture.secret_publications;
      };
    };
  root_service =
    root_offers:
    head
      (head
        (sunshine.implementation {
          settings = {
            region = { };
            web_interface = null;
            pairing = null;
          };
          dependencies = {
            login = session_login;
            realizations = {
              audio = audio_offers audio;
              root = root_offers;
            };
            inherit graphics;
            region = { };
            secrets = fixture.secret_publications;
          };
        }).interface.realization.services
      ).services;
  root_offer = path: session_variables: {
    inherit path;
    entry_names = { };
    value = { inherit session_variables; };
  };
  root_environment =
    (root_service [
      (root_offer
        [ "flavors" "desktop" "hardware" "peripherals" "printing" ]
        [
          {
            name = "CUPS_DATADIR";
            value = "/usr/share/cups";
          }
        ]
      )
      (root_offer
        [ "flavors" "desktop" "hardware" "graphics" "card" ]
        [ graphics_variables ]
      )
    ]).invocation.environment;
  graphics_service =
    stated_graphics:
    head
      (head
        (sunshine.implementation {
          settings = {
            region = { };
            web_interface = null;
            pairing = null;
          };
          dependencies = {
            login = session_login;
            realizations.audio = audio_offers audio;
            graphics = stated_graphics;
            region = { };
            secrets = fixture.secret_publications;
          };
        }).interface.realization.services
      ).services;
  configuration_target = "/var/lib/sunshine/.config/sunshine/sunshine.conf";
  configuration_invocations =
    outcome:
    let
      configuration_presence =
        invocation: elem configuration_target (invocation_texts invocation);
    in
    filter configuration_presence (transition_invocations outcome);
  configuration_text =
    outcome:
    let
      configuration_invocation = head (configuration_invocations outcome);
    in
    elemAt (invocation_texts configuration_invocation) 4;
  audio_offer = user: value: {
    path = [
      "preferences"
      user
      "session"
      "audio"
    ];
    entry_names = { inherit user; };
    inherit value;
  };
  audio_offers =
    sockets: cymenixos.packages.lib.mapAttrsToList audio_offer sockets;
  audio.alice.socket = {
    protocol = "pulseaudio";
    path = "pulse/native";
  };
  session_login.presence = { inherit account_program; };
  login_implementation =
    login:
    sunshine.implementation {
      settings = {
        region = { };
        web_interface = null;
        pairing = null;
      };
      dependencies = quiet // {
        inherit login;
        realizations.audio = audio_offers audio;
      };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  implementation = login_implementation session_login;
  stated_implementation = sunshine.implementation {
    settings = {
      region = { };
      web_interface = null;
    };
    settings.pairing = {
      state = fixture.secret;
      certificate = fixture.secret;
      key = fixture.secret;
    };
    dependencies = quiet // {
      login = session_login;
      realizations.audio = audio_offers audio;
    };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  invocation_texts =
    invocation: map (argument: argument.text) invocation.arguments;
  invocation_target =
    invocation:
    let
      texts = invocation_texts invocation;
    in
    elemAt texts (length texts - 1);
  secret_publication =
    invocation:
    let
      texts = invocation_texts invocation;
    in
    length texts == 6 && match "/run/secrets/.*" (elemAt texts 4) != null;
  last_invocation = invocations: elemAt invocations (length invocations - 1);
  transition_invocations =
    outcome: (head outcome.interface.realization.root).phases.transition;
  credential_implementation = sunshine.implementation {
    settings = {
      region = { };
      pairing = null;
    };
    settings.web_interface = {
      account = "alice";
      password = fixture.secret;
    };
    dependencies = quiet // {
      login = session_login;
      realizations.audio = audio_offers audio;
    };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  unclaimed_implementation = sunshine.implementation {
    settings = {
      region = { };
      pairing = null;
    };
    settings.web_interface = {
      account = "alice";
      password = fixture.unclaimed_secret;
    };
    dependencies = quiet // {
      login = session_login;
      realizations.audio = audio_offers audio;
    };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  foreign_audio = audio // {
    bob.socket = {
      protocol = "jack";
      path = "jack/default";
    };
  };
  foreign_implementation = sunshine.implementation {
    settings = {
      region = { };
      web_interface = null;
      pairing = null;
    };
    dependencies = quiet // {
      login = session_login;
      realizations.audio = audio_offers foreign_audio;
    };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  foreign_text =
    (head
      (head
        (text_sunshine.implementation {
          settings = {
            region = { };
            web_interface = null;
            pairing = null;
          };
          dependencies = quiet // {
            login = session_login;
            realizations.audio = audio_offers foreign_audio;
          };
        }).interface.realization.services
      ).services
    ).invocation.program;
  text_packages = {
    acl = "/acl";
    coreutils = "/coreutils";
    sunshine = "/sunshine";
    util-linux = "/util-linux";
    writeTextFile = file: file.name;
    writeShellApplication = application: application.text;
    writeText = _: text: text;
    inherit (cymenixos.packages) lib;
  };
  text_sunshine = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  text_implementation = text_sunshine.implementation {
    settings = {
      region = { };
      web_interface = null;
      pairing = null;
    };
    dependencies = quiet // {
      login = session_login;
      realizations.audio = audio_offers audio;
    };
  };
  text_service = head (head text_implementation.interface.realization.services)
    .services;
  sound_text = text_service.invocation.program;
  realization_value =
    channel: head implementation.interface.realization.${channel};
  root_work = realization_value "root";
  firewall_work = realization_value "firewall";
  service = head (realization_value "services").services;
  inherit (realization_value "authorization") needs;
  state_invocation = head root_work.phases.transition;
  argument_text = argument: argument.text;
  need_summary = need: {
    service_account = need.principal.name;
    inherit (need) actions mechanisms;
    kind_name = need.resource.kind.name;
    inherit (need.resource.kind) escalations;
  };
  need_errors =
    authorization: permission.need.errors { inherit authorization needs; };
  acknowledged_authorization.service_accounts.sunshine.acknowledgement =
    permission.acknowledgement.machine_authority;
  remote_desktop.remote.desktop.adapter = [ "sunshine" ];
  machine_errors =
    security:
    (fixture.machine {
      flavor = {
        network = remote_desktop;
        services.message_bus.adapter = "dbus";
        session.login.adapter = "elogind";
        inherit security;
      };
    }).errors;
  absence = kind_name: action_name: {
    variant = "acknowledgement_absence";
    path = [
      "service_accounts"
      "sunshine"
      "acknowledgement"
    ];
    inherit kind_name action_name;
  };
in
[
  {
    name = "the state, the certificate and the key of the pairing of a sunshine are its secrets";
    outcome = (head stated_implementation.interface.realization.secrets).secrets;
    expectation = [
      {
        name = "sunshine/state";
        source = fixture.secret;
        owner = null;
      }
      {
        name = "sunshine/certificate";
        source = fixture.secret;
        owner = null;
      }
      {
        name = "sunshine/key";
        source = fixture.secret;
        owner = null;
      }
    ];
  }
  {
    name =
      "a password of the web interface that no adapter of the secrets claims is an error at its"
      + " setting";
    outcome = map (stated_error: stated_error.path) unclaimed_implementation.errors;
    expectation = [
      [
        "adapters"
        "sunshine"
        "web_interface"
        "password"
      ]
    ];
  }
  {
    name = "the account of the web interface of sunshine takes its password from its secret";
    outcome = {
      inherit (head credential_implementation.interface.realization.secrets) secrets;
      credentials =
        let
          invocation = last_invocation (transition_invocations credential_implementation);
        in
        {
          program = baseNameOf invocation.program;
          arguments = invocation_texts invocation;
        };
    };
    expectation = {
      secrets = [
        {
          name = "sunshine/web_interface_password";
          source = fixture.secret;
          owner = null;
        }
      ];
      credentials = {
        program = "sunshine-credentials";
        arguments = [
          configuration_target
          "alice"
        ];
      };
    };
  }
  {
    name =
      "a sunshine owns its writable state and its configuration and retains no state of its own"
      + " unless its settings name one";
    outcome = map invocation_target (transition_invocations implementation);
    expectation = [
      "/var/lib/sunshine"
      "/var/lib/sunshine/.config"
      "/var/lib/sunshine/.config/sunshine"
      "/var/lib/sunshine/.config/sunshine/credentials"
      "/var/lib/sunshine"
      configuration_target
    ];
  }
  {
    name = "a stated pairing of sunshine writes its state, its certificate and its key for it";
    outcome = map invocation_texts (
      filter secret_publication (transition_invocations stated_implementation)
    );
    expectation = [
      [
        "-D"
        "--owner=sunshine"
        "--group=sunshine"
        "--mode=0600"
        "/run/secrets/sunshine/state"
        "/var/lib/sunshine/.config/sunshine/sunshine_state.json"
      ]
      [
        "-D"
        "--owner=sunshine"
        "--group=sunshine"
        "--mode=0600"
        "/run/secrets/sunshine/certificate"
        "/var/lib/sunshine/.config/sunshine/credentials/cacert.pem"
      ]
      [
        "-D"
        "--owner=sunshine"
        "--group=sunshine"
        "--mode=0600"
        "/run/secrets/sunshine/key"
        "/var/lib/sunshine/.config/sunshine/credentials/cakey.pem"
      ]
    ];
  }
  {
    name = "a sunshine yields no error of its own";
    outcome = implementation.errors or [ ];
    expectation = [ ];
  }
  {
    name = "a sunshine whose login knows no active session cannot reach its sound";
    outcome =
      map cymenixos.error.description
        (login_implementation { presence = null; }).errors;
    expectation = [
      "login: no mechanism for action use of resource audio of kind audio"
    ];
  }
  {
    name = "a sunshine of a flavor without a login cannot reach its sound";
    outcome =
      map (stated_error: stated_error.variant)
        (login_implementation null).errors;
    expectation = [ "mechanism_absence" ];
  }
  {
    name = "a sunshine reaches the sound server of the account of the active session";
    outcome = map (pattern: match pattern sound_text != null) [
      ".*account_name=[$][(]${account_program}[)].*"
      ".*runtime_directory=\"/run/user/[$]account_identifier\".*"
      ".*sound_socket=\"[$]runtime_directory/[$]socket_path\".*"
      ".*grant_sound_access user:sunshine:rw \"[$]sound_socket\".*"
      ".*--reuid \"[$]account_name\".*setfacl --physical --modify.*"
      ".*export PULSE_SERVER=\"unix:[$]sound_socket\".*"
      ".*\"[$]@\" &.*"
    ];
    expectation = [
      true
      true
      true
      true
      true
      true
      true
    ];
  }
  {
    name = "a sunshine reads the socket of every user from the interface of the sound";
    outcome = match ".*done < alice pulse/native\n.*" sound_text != null;
    expectation = true;
  }
  {
    name = "a sunshine refuses a sound socket of a protocol other than pulseaudio";
    outcome = map cymenixos.error.description foreign_implementation.errors;
    expectation = [
      (
        "audio.bob.socket.protocol: expected a sound socket of pulseaudio, "
        + "which PULSE_SERVER names, found jack"
      )
    ];
  }
  {
    name = "a sound socket of another protocol stays out of the table of the sockets";
    outcome = match ".*done < alice pulse/native\n.*" foreign_text != null;
    expectation = true;
  }
  {
    name = "a sunshine streams without sound for an account without a sound server";
    outcome =
      match ".*if \\[ -n \"[$]socket_path\" ]; then.*export PULSE_SERVER.*fi.*" sound_text
      != null;
    expectation = true;
  }
  {
    name = "a sunshine takes the session variables of its graphics from the graphics port";
    outcome = (graphics_service graphics).invocation.environment;
    expectation = {
      HOME = "/var/lib/sunshine";
      GBM_BACKENDS_PATH = "/usr/lib/gbm";
      LD_LIBRARY_PATH = "/mesa/lib";
    };
  }
  {
    name = "a sunshine joins the variables of every graphics device with their separator";
    outcome =
      (graphics_service two_graphics).invocation.environment.LD_LIBRARY_PATH;
    expectation = "/mesa/lib:/nvidia/lib";
  }
  {
    name =
      "the daemon of a sunshine receives every session variable the root of its flavor offers,"
      + " such as one of cups, and a variable its graphics offer in the root too only once";
    outcome = {
      inherit (root_environment) CUPS_DATADIR GBM_BACKENDS_PATH;
    };
    expectation = {
      CUPS_DATADIR = "/usr/share/cups";
      GBM_BACKENDS_PATH = "/usr/lib/gbm";
    };
  }
  {
    name = "a sunshine reads no file of the root for its environment";
    outcome = match ".*/etc/environment.*" sound_text;
    expectation = null;
  }
  {
    name = "a sunshine writes the language of the region of its users into its configuration";
    outcome = configuration_text (
      region_implementation { alice = stated_region "de"; } { }
    );
    expectation = "locale = de\n";
  }
  {
    name = "a stated language of the region of a remote desktop reaches its configuration";
    outcome = configuration_text (
      region_implementation { alice = stated_region "de"; } { language.code = "fr"; }
    );
    expectation = "locale = fr\n";
  }
  {
    name = "a declined region retains the language sunshine has by default";
    outcome = configuration_text (
      region_implementation { alice = stated_region "de"; } null
    );
    expectation = "";
  }
  {
    name = "users of different languages retain the language sunshine has by default";
    outcome = configuration_text (
      region_implementation {
        alice = stated_region "de";
        bob = stated_region "fr";
      } { }
    );
    expectation = "";
  }
  {
    name = "a sunshine creates its state before it writes its configuration";
    outcome = map invocation_target (
      transition_invocations (
        region_implementation { alice = stated_region "de"; } { }
      )
    );
    expectation = [
      "/var/lib/sunshine"
      "/var/lib/sunshine/.config"
      "/var/lib/sunshine/.config/sunshine"
      "/var/lib/sunshine/.config/sunshine/credentials"
      "/var/lib/sunshine"
      configuration_target
    ];
  }
  {
    name = "a sunshine ends once the active account changes, so its supervisor starts it anew";
    outcome = map (pattern: match pattern sound_text != null) [
      ".*if \\[ \"[$]active_account\" != \"[$]account_name\" ]; then.*exit 0.*"
      ".*trap 'exit 0' TERM.*"
    ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "a sunshine ends with every exit of its wrapper, so it never runs orphaned";
    outcome = map (pattern: match pattern sound_text != null) [
      ".*end_sunshine[(][)] [{].*kill \"[$]sunshine_process\".*wait \"[$]sunshine_process\".*"
      ".*sunshine_process=[$]!.*trap end_sunshine EXIT.*"
    ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "a sunshine treats an error of the request for the account as a change";
    outcome = map (pattern: match pattern sound_text != null) [
      ".*if ! active_account=[$][(]${account_program}[)]; then.*exit 1.*"
    ];
    expectation = [ true ];
  }
  {
    name = "a sunshine offers its realization in eight channels";
    outcome = attrNames implementation.interface.realization;
    expectation = [
      "authorization"
      "devices"
      "early"
      "firewall"
      "probes"
      "root"
      "secrets"
      "services"
    ];
  }
  {
    name = "a sunshine needs the capture, the input devices and its ports";
    outcome = map need_summary needs;
    expectation = [
      {
        service_account = "sunshine";
        kind_name = "graphics";
        actions = [ "capture" ];
        escalations = [ "capture" ];
        mechanisms = [
          "capability"
          "group"
        ];
      }
      {
        service_account = "sunshine";
        kind_name = "input_devices";
        actions = [ "read" ];
        escalations = [ "read" ];
        mechanisms = [
          "group"
          "device_rule"
        ];
      }
      {
        service_account = "sunshine";
        kind_name = "input_device_creation";
        actions = [ "create" ];
        escalations = [ "create" ];
        mechanisms = [
          "group"
          "device_rule"
        ];
      }
      {
        service_account = "sunshine";
        kind_name = "network";
        actions = [ "listen" ];
        escalations = [ ];
        mechanisms = [ "firewall_opening" ];
      }
      {
        service_account = "sunshine";
        kind_name = "audio";
        actions = [ "use" ];
        escalations = [ ];
        mechanisms = [ "file_access_control_list" ];
      }
    ];
  }
  {
    name = "an authorization without acknowledgement refuses every escalation";
    outcome = need_errors { };
    expectation = [
      (absence "graphics" "capture")
      (absence "input_devices" "read")
      (absence "input_device_creation" "create")
    ];
  }
  {
    name = "an authorization that acknowledges sunshine accepts its needs";
    outcome = need_errors acknowledged_authorization;
    expectation = [ ];
  }
  {
    name = "an absent acknowledgement of sunshine has the text of the rule";
    outcome = cymenixos.error.description (head (need_errors { }));
    expectation =
      "service_accounts.sunshine.acknowledgement: action capture of "
      + "resource kind graphics equals the authority of the machine, no "
      + "acknowledgement";
  }
  {
    name =
      "a machine with sunshine and no authorization is an error at the realization of its"
      + " needs and of those of the login";
    outcome = machine_errors { };
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "flavors"
          "console"
          "network"
          "remote"
          "desktop"
          "adapters"
          "sunshine"
          "realization"
          "authorization"
        ];
        expectation = "a selected adapter that reads the channel authorization";
        finding = "none";
      }
      {
        variant = "type_mismatch";
        path = [
          "flavors"
          "console"
          "session"
          "login"
          "realization"
          "authorization"
        ];
        expectation = "a selected adapter that reads the channel authorization";
        finding = "none";
      }
    ];
  }
  {
    name = "a machine whose authorization acknowledges sunshine has no error";
    outcome = machine_errors {
      authorization = {
        adapter = "polkit";
        inherit (acknowledged_authorization) service_accounts;
      };
    };
    expectation = [ ];
  }
  {
    name = "a sunshine runs as its account with the capture capability alone";
    outcome = {
      inherit (service) name;
      program = baseNameOf service.invocation.program;
      arguments = map argument_text service.invocation.arguments;
      inherit (service.invocation) environment;
    };
    expectation = {
      name = "sunshine";
      program = "sunshine-sound";
      arguments = [
        "${cymenixos.packages.util-linux}/bin/setpriv"
        "--reuid=sunshine"
        "--regid=sunshine"
        "--init-groups"
        "--bounding-set=-all,+sys_admin"
        "--inh-caps=+sys_admin"
        "--ambient-caps=+sys_admin"
        "--"
        "${cymenixos.packages.sunshine}/bin/sunshine"
        configuration_target
      ];
      environment.HOME = "/var/lib/sunshine";
    };
  }
  {
    name = "a sunshine starts after the login of its flavor, which answers for the active account";
    outcome = map (port: port.key) service.dependencies;
    expectation = [ "flavors.(flavor).session.login" ];
  }
  {
    name = "a sunshine opens its ports of TCP and UDP in the firewall";
    outcome = firewall_work.openings;
    expectation = [
      {
        protocol = "transmission_control_protocol";
        port = 47984;
      }
      {
        protocol = "transmission_control_protocol";
        port = 47989;
      }
      {
        protocol = "transmission_control_protocol";
        port = 47990;
      }
      {
        protocol = "transmission_control_protocol";
        port = 48010;
      }
      {
        protocol = "user_datagram_protocol";
        port = 47998;
      }
      {
        protocol = "user_datagram_protocol";
        port = 47999;
      }
      {
        protocol = "user_datagram_protocol";
        port = 48000;
      }
      {
        protocol = "user_datagram_protocol";
        port = 48002;
      }
      {
        protocol = "user_datagram_protocol";
        port = 48010;
      }
    ];
  }
  {
    name = "a sunshine hands the device manager its rules of uinput and uhid";
    outcome =
      map (derivation: derivation.name)
        (realization_value "devices").rules.derivations;
    expectation = [ "sunshine-udev-rules" ];
  }
  {
    name = "a sunshine loads the modules of uinput and uhid at the start";
    outcome = (realization_value "early").modules.start;
    expectation = [
      "uinput"
      "uhid"
    ];
  }
  {
    name = "a sunshine retains its account in the groups of input and graphics";
    outcome = root_work.service_accounts;
    expectation = [
      {
        name = "sunshine";
        home = "/var/lib/sunshine";
        groups = [
          "input"
          "uinput"
          "render"
          "video"
        ];
      }
    ];
  }
  {
    name = "a sunshine gives uinput to its group alone and to no session";
    outcome = session_uinput_lines;
    expectation = [ ];
  }
  {
    name = "a sunshine creates its home in the transition";
    outcome = {
      program = baseNameOf state_invocation.program;
      arguments = map argument_text state_invocation.arguments;
    };
    expectation = {
      program = "install";
      arguments = [
        "--directory"
        "--owner=sunshine"
        "--group=sunshine"
        "--mode=0700"
        "/var/lib/sunshine"
      ];
    };
  }
  {
    name =
      "a sunshine reads the login, the graphics of its flavor, the region of every user of"
      + " its flavor, the sound every user offers in the channel audio and the secrets";
    outcome = attrNames sunshine.dependencies;
    expectation = [
      "graphics"
      "login"
      "realizations"
      "region"
      "secrets"
    ];
  }
  {
    name = "a sunshine states its pairing, its web interface and the exception of the region";
    outcome = attrNames sunshine.settings.fields;
    expectation = [
      "pairing"
      "region"
      "web_interface"
    ];
  }
  {
    name = "a sunshine may decline the region of its users";
    outcome = map (stated_error: stated_error.variant) (
      cymenixos.type.errors {
        type = sunshine.settings;
        value.region = null;
      }
    );
    expectation = [ ];
  }
]

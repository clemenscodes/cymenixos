{ cymenixos, platform, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    filter
    head
    isString
    match
    readFile
    split
    tail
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
  region_of = code: {
    language = {
      inherit code;
      locale = "${code}_DE.UTF-8";
      tag = code;
    };
  };
  region_implementation =
    region: exception:
    text_sunshine.implementation {
      node.region = exception;
      settings.state = null;
      dependencies = {
        login = session_login;
        inherit audio region;
        graphics = { };
      };
      contributions = [ ];
    };
  graphics_service =
    stated_graphics:
    head
      (head
        (sunshine.implementation {
          node.region = { };
          settings.state = null;
          dependencies = {
            login = session_login;
            inherit audio;
            graphics = stated_graphics;
            region = { };
          };
          contributions = [ ];
        }).contributions
      ).value.services;
  configuration_steps =
    outcome:
    let
      configuration_presence = step: step.name == "remote_desktop_configuration";
    in
    filter configuration_presence (hierarchy_steps outcome);
  configuration_text =
    outcome:
    let
      configuration_step = head (configuration_steps outcome);
      source = head (
        tail (tail (tail (tail configuration_step.invocation.arguments)))
      );
    in
    source.text;
  audio.alice.socket = {
    protocol = "pulseaudio";
    path = "pulse/native";
  };
  session_login.presence = {
    device_marker = "uaccess";
    inherit account_program;
  };
  login_implementation =
    login:
    sunshine.implementation {
      node.region = { };
      settings.state = null;
      dependencies = quiet // {
        inherit login audio;
      };
      contributions = [ ];
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  implementation = login_implementation session_login;
  stated_implementation = sunshine.implementation {
    node.region = { };
    settings.state = {
      state_file = "/run/secrets/sunshine/state";
      certificate_file = "/run/secrets/sunshine/certificate";
      key_file = "/run/secrets/sunshine/key";
    };
    dependencies = quiet // {
      login = session_login;
      inherit audio;
    };
    contributions = [ ];
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  placement_record = step: {
    inherit (step) name predecessors;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  hierarchy_steps =
    outcome:
    (head (
      filter (
        c: concatStringsSep "." c.receiver.path == "flavors.base.hierarchy"
      ) outcome.contributions
    )).value.steps.transition;
  foreign_audio = audio // {
    bob.socket = {
      protocol = "jack";
      path = "jack/default";
    };
  };
  foreign_implementation = sunshine.implementation {
    node.region = { };
    settings.state = null;
    dependencies = quiet // {
      login = session_login;
      audio = foreign_audio;
    };
    contributions = [ ];
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  foreign_text =
    (head
      (head
        (text_sunshine.implementation {
          node.region = { };
          settings.state = null;
          dependencies = quiet // {
            login = session_login;
            audio = foreign_audio;
          };
        }).contributions
      ).value.services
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
    node.region = { };
    settings.state = null;
    dependencies = quiet // {
      login = session_login;
      inherit audio;
    };
  };
  text_service = head (head text_implementation.contributions).value.services;
  sound_text = text_service.invocation.program;
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  contribution_value =
    receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence implementation.contributions)).value;
  hierarchy = contribution_value "flavors.base.hierarchy";
  firewall_work = contribution_value "flavors.network.protection.firewall";
  service = head (contribution_value "flavors.startup.init").services;
  inherit (contribution_value "flavors.security.authorization") needs;
  step = head hierarchy.steps.transition;
  argument_text = argument: argument.text;
  need_summary = need: {
    service_identity = need.principal.name;
    inherit (need) actions mechanisms;
    kind_name = need.resource.kind.name;
    inherit (need.resource.kind) escalations;
  };
  need_errors =
    authorization: permission.need.errors { inherit authorization needs; };
  acknowledged_authorization.service_identities.sunshine.acknowledgement =
    permission.acknowledgement.machine_authority;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  remote_desktop.remote.desktop.adapter = "sunshine";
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
      "service_identities"
      "sunshine"
      "acknowledgement"
    ];
    inherit kind_name action_name;
  };
in
[
  {
    name = "a sunshine keeps no state of its own unless its settings name one";
    outcome = map (step: step.name) (hierarchy_steps implementation);
    expectation = [ "remote_desktop_state" ];
  }
  {
    name = "a stated state of sunshine places its state, its certificate and its key for it";
    outcome = map placement_record (tail (hierarchy_steps stated_implementation));
    expectation = [
      {
        name = "remote_desktop_state_file";
        predecessors = [ "remote_desktop_state" ];
        arguments = [
          "-D"
          "--owner=sunshine"
          "--group=sunshine"
          "--mode=0600"
          "/run/secrets/sunshine/state"
          "/var/lib/sunshine/.config/sunshine/sunshine_state.json"
        ];
      }
      {
        name = "remote_desktop_certificate";
        predecessors = [ "remote_desktop_state" ];
        arguments = [
          "-D"
          "--owner=sunshine"
          "--group=sunshine"
          "--mode=0600"
          "/run/secrets/sunshine/certificate"
          "/var/lib/sunshine/.config/sunshine/credentials/cacert.pem"
        ];
      }
      {
        name = "remote_desktop_key";
        predecessors = [ "remote_desktop_state" ];
        arguments = [
          "-D"
          "--owner=sunshine"
          "--group=sunshine"
          "--mode=0600"
          "/run/secrets/sunshine/key"
          "/var/lib/sunshine/.config/sunshine/credentials/cakey.pem"
        ];
      }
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
    name = "a sunshine reads no file of the hierarchy for its environment";
    outcome = match ".*/etc/environment.*" sound_text;
    expectation = null;
  }
  {
    name = "a sunshine writes the language of the region of its users into its configuration";
    outcome = configuration_text (
      region_implementation { alice = region_of "de"; } { }
    );
    expectation = "locale = de\n";
  }
  {
    name = "a stated language of the region of a remote desktop reaches its configuration";
    outcome = configuration_text (
      region_implementation { alice = region_of "de"; } { language.code = "fr"; }
    );
    expectation = "locale = fr\n";
  }
  {
    name = "a declined region keeps the language sunshine has by default";
    outcome = configuration_steps (
      region_implementation { alice = region_of "de"; } { presence = "absence"; }
    );
    expectation = [ ];
  }
  {
    name = "users of different languages keep the language sunshine has by default";
    outcome = configuration_steps (
      region_implementation {
        alice = region_of "de";
        bob = region_of "fr";
      } { }
    );
    expectation = [ ];
  }
  {
    name = "a sunshine places its configuration before its state";
    outcome = map (step: step.name) (
      hierarchy_steps (region_implementation { alice = region_of "de"; } { })
    );
    expectation = [
      "remote_desktop_state"
      "remote_desktop_configuration"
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
    name = "a sunshine contributes to six receivers";
    outcome = map receiver_name implementation.contributions;
    expectation = [
      "flavors.startup.init"
      "flavors.security.authorization"
      "flavors.network.protection.firewall"
      "flavors.hardware.devices"
      "flavors.startup.initramfs"
      "flavors.base.hierarchy"
    ];
  }
  {
    name = "a sunshine needs the capture, the input devices and its ports";
    outcome = map need_summary needs;
    expectation = [
      {
        service_identity = "sunshine";
        kind_name = "graphics";
        actions = [ "capture" ];
        escalations = [ "capture" ];
        mechanisms = [
          "capability"
          "group"
        ];
      }
      {
        service_identity = "sunshine";
        kind_name = "input_devices";
        actions = [ "read" ];
        escalations = [ "read" ];
        mechanisms = [
          "group"
          "device_rule"
        ];
      }
      {
        service_identity = "sunshine";
        kind_name = "input_device_creation";
        actions = [ "create" ];
        escalations = [ "create" ];
        mechanisms = [
          "group"
          "device_rule"
        ];
      }
      {
        service_identity = "sunshine";
        kind_name = "network";
        actions = [ "listen" ];
        escalations = [ ];
        mechanisms = [ "firewall_opening" ];
      }
      {
        service_identity = "sunshine";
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
      "service_identities.sunshine.acknowledgement: action capture of "
      + "resource kind graphics equals the authority of the machine, no "
      + "acknowledgement";
  }
  {
    name = "a machine with sunshine and no authorization is a delivery absence";
    outcome = machine_errors { };
    expectation = [
      {
        variant = "delivery_absence";
        path = [
          "flavors"
          "console"
          "network"
          "remote"
          "desktop"
          "contributions"
          1
        ];
        key = "flavors.(flavor).security.authorization";
      }
      {
        variant = "delivery_absence";
        path = [
          "flavors"
          "console"
          "session"
          "login"
          "contributions"
          4
        ];
        key = "flavors.(flavor).security.authorization";
      }
    ];
  }
  {
    name = "a machine whose authorization acknowledges sunshine has no error";
    outcome = machine_errors {
      authorization = {
        adapter = "polkit";
        inherit (acknowledged_authorization) service_identities;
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
    outcome = map (
      derivation: derivation.name
    ) (contribution_value "flavors.hardware.devices").rules.derivations;
    expectation = [ "sunshine-udev-rules" ];
  }
  {
    name = "a sunshine loads the modules of uinput and uhid at the start";
    outcome = (contribution_value "flavors.startup.initramfs").modules.start;
    expectation = [
      "uinput"
      "uhid"
    ];
  }
  {
    name = "a sunshine keeps its account in the groups of input and graphics";
    outcome = hierarchy.service_accounts;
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
    name = "a sunshine creates its home after the activation";
    outcome = {
      inherit (step) name predecessors;
      program = baseNameOf step.invocation.program;
      arguments = map argument_text step.invocation.arguments;
    };
    expectation = {
      name = "remote_desktop_state";
      predecessors = [ "activation" ];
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
]

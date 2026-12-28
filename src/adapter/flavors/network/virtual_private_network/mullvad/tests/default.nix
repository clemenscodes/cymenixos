{ cymenixos, fixture }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    concatStringsSep
    elem
    elemAt
    filter
    head
    isString
    match
    split
    ;
  inherit (cymenixos) filling packages type;
  inherit (packages)
    coreutils
    gnugrep
    iproute2
    writeShellApplication
    ;
  mullvad_package = packages.mullvad;
  node_path = "flavors/network/virtual_private_network";
  mullvad = cymenixos.tree.nodes.${node_path}.adapters.mullvad;
  account.account_identifier = fixture.secret;
  filled_settings = filling {
    type = mullvad.settings;
    value = account;
  };
  bare_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = mullvad.settings;
        inherit value;
      }
    );
  settings_errors = value: bare_errors (account // value);
  node = {
    local_network.access = false;
    connection.automation = false;
  };
  implementation_outcome =
    stated_node: name_resolution:
    mullvad.implementation {
      node = stated_node;
      settings = filled_settings;
      dependencies.realizations = { inherit name_resolution; };
      dependencies.secrets = fixture.secret_publications;
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  implementation = implementation_outcome node;
  locked_down = mullvad.implementation {
    inherit node;
    settings = filled_settings // {
      lockdown = true;
    };
    dependencies.realizations.name_resolution = [ ];
    dependencies.secrets = fixture.secret_publications;
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  isolated_outcome = implementation [ ];
  declared_device = mullvad.implementation {
    inherit node;
    settings = filling {
      type = mullvad.settings;
      value = account // {
        device = fixture.secret;
      };
    };
    dependencies.realizations.name_resolution = [ ];
    dependencies.secrets = fixture.secret_publications;
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  unclaimed_account = mullvad.implementation {
    inherit node;
    settings = filling {
      type = mullvad.settings;
      value.account_identifier = fixture.unclaimed_secret;
    };
    dependencies.realizations.name_resolution = [ ];
    dependencies.secrets = fixture.secret_publications;
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  device_start = writeShellApplication {
    name = "mullvad-daemon-start";
    runtimeInputs = [
      iproute2
      coreutils
      gnugrep
    ];
    text = ''
      until [ -n "$(ip route show default)" ] || [ -n "$(ip -6 route show default)" ]; do
        sleep 0.5
      done
      device_state=/etc/mullvad-vpn/device.json
      login_state=absence
      if [ -e "$device_state" ] && grep -q logged_in "$device_state"; then
        login_state=presence
      fi
      if [ -r "/run/secrets/mullvad/device" ] && [ "$login_state" = absence ]; then
        install -D --mode 0600 "/run/secrets/mullvad/device" /etc/mullvad-vpn/device.json
        touch /run/mullvad-vpn-device-present
        echo "mullvad: the declared device was written"
      fi
      exec ${mullvad_package}/bin/mullvad-daemon -v --disable-stdout-timestamps
    '';
  };
  text_packages = packages // {
    writeShellApplication = arguments: {
      outPath = "\n${arguments.text}\n";
    };
  };
  mullvad_text = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  setup_lines =
    stated_node: stated_settings:
    let
      outcome = mullvad_text.implementation {
        node = stated_node;
        settings = filling {
          type = mullvad.settings;
          value = account // stated_settings;
        };
        dependencies.realizations.name_resolution = [ ];
        dependencies.secrets = fixture.secret_publications;
        collection = { };
        entries = { };
        manifest = { };
        context = { };
      };
      lines = filter isString (split "\n" (setup outcome).invocation.program);
      trimmed_line = line: head (match " *(.*)" line);
    in
    map trimmed_line lines;
  command_lines =
    stated_node: stated_settings:
    let
      command_pattern = concatStringsSep "|" [
        "mullvad (relay|anti-censorship|auto-connect|connect|disconnect).*"
        "mullvad tunnel set (ipv6|quantum-resistant|daita).*"
        "sleep [0-9]+[.][0-9]{2}"
      ];
      command_presence = line: match command_pattern line != null;
    in
    filter command_presence (setup_lines stated_node stated_settings);
  reconnection_errors =
    stated_node:
    let
      outcome = mullvad.implementation {
        node = stated_node;
        settings = filling {
          type = mullvad.settings;
          value = account // {
            reconnection = { };
          };
        };
        dependencies.realizations.name_resolution = [ ];
        dependencies.secrets = fixture.secret_publications;
        collection = { };
        entries = { };
        manifest = { };
        context = { };
      };
    in
    map (stated_error: stated_error.variant) outcome.errors;
  automatic_node = node // {
    connection.automation = true;
  };
  resolved_outcome = implementation [
    { value.resolvconf_program = "/nix/store/hash-openresolv/bin/resolvconf"; }
  ];
  realization_value =
    outcome: channel: head outcome.interface.realization.${channel};
  services = outcome: (realization_value outcome "services").services;
  daemon = outcome: head (services outcome);
  setup = outcome: elemAt (services outcome) 1;
  root_work = outcome: realization_value outcome "root";
  search_path = outcome: (daemon outcome).invocation.environment.PATH;
  isolated_pattern = "/nix/store/[^:]*-iproute2-[^:]*/bin";
  resolved_pattern = "${isolated_pattern}:/nix/store/hash-openresolv/bin";
  argument_text = argument: argument.text;
  program_path = program: program.path;
in
[
  {
    name = "the account number and the device of a mullvad are its secrets";
    outcome = (realization_value declared_device "secrets").secrets;
    expectation = [
      {
        name = "mullvad/account_identifier";
        source = "${fixture.secret}";
        owner = null;
      }
      {
        name = "mullvad/device";
        source = "${fixture.secret}";
        owner = null;
      }
    ];
  }
  {
    name = "an account number that no adapter of the secrets claims is an error at its setting";
    outcome = map (stated_error: stated_error.path) unclaimed_account.errors;
    expectation = [
      [
        "adapters"
        "mullvad"
        "account_identifier"
      ]
    ];
  }
  {
    name = "a mullvad names the secret of its account number";
    outcome = filled_settings.account_identifier;
    expectation = "${fixture.secret}";
  }
  {
    name = "a mullvad without the secret of its account number misses a field";
    outcome = bare_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a secret of the account number that is a number is refused";
    outcome = settings_errors { account_identifier = 1; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the setup of a mullvad reads the account number from its written secret";
    outcome = elem ''account="$(cat "/run/secrets/mullvad/account_identifier")"'' (
      setup_lines node { }
    );
    expectation = true;
  }
  {
    name = "a mullvad blocks nothing by default";
    outcome = filled_settings.blocked_content;
    expectation = [ ];
  }
  {
    name = "a mullvad with blocked content conforms";
    outcome = settings_errors {
      blocked_content = [
        "advertisements"
        "adult_content"
      ];
    };
    expectation = [ ];
  }
  {
    name = "a kind of content that the adapter does not name is refused";
    outcome = settings_errors { blocked_content = [ "news" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "mullvad retains the local network reachable or blocks it as the port states";
    outcome =
      map
        (
          access:
          filter (line: match "mullvad lan .*" line != null) (
            setup_lines (node // { local_network = { inherit access; }; }) { }
          )
        )
        [
          true
          false
        ];
    expectation = [
      [ "mullvad lan set allow" ]
      [ "mullvad lan set block" ]
    ];
  }
  {
    name = "the local network is no setting of mullvad but of its port";
    outcome = settings_errors { local_network.access = true; };
    expectation = [ "field_excess" ];
  }
  {
    name =
      "a mullvad offers its realization in the channels persistence, probes, root, secrets"
      + " and services";
    outcome = attrNames isolated_outcome.interface.realization;
    expectation = [
      "persistence"
      "probes"
      "root"
      "secrets"
      "services"
    ];
  }
  {
    name = "a mullvad retains its device and its settings across a renewed root";
    outcome = realization_value isolated_outcome "persistence";
    expectation = {
      directories = [
        {
          path = "/etc/mullvad-vpn";
          mode = "0700";
        }
        {
          path = "/var/cache/mullvad-vpn";
          mode = "0755";
        }
      ];
    };
  }
  {
    name = "a mullvad runs its daemon and its setup as services";
    outcome = map (service: service.name) (services isolated_outcome);
    expectation = [
      "mullvad_daemon"
      "mullvad_setup"
    ];
  }
  {
    name = "the daemon of a mullvad starts once the machine has a route and logs no debugging";
    outcome = {
      program = baseNameOf (daemon isolated_outcome).invocation.program;
      arguments = map argument_text (daemon isolated_outcome).invocation.arguments;
    };
    expectation = {
      program = "mullvad-daemon-start";
      arguments = [ ];
    };
  }
  {
    name = "the daemon of a mullvad finds iproute2 and the resolution";
    outcome = {
      isolated_outcome =
        match isolated_pattern (search_path isolated_outcome) != null;
      resolved_outcome =
        match resolved_pattern (search_path resolved_outcome) != null;
    };
    expectation = {
      isolated_outcome = true;
      resolved_outcome = true;
    };
  }
  {
    name = "the setup of a mullvad retries its configuration every five seconds and rests";
    outcome = map (line: elem line (setup_lines node { })) [
      "sleep 5"
      "exec sleep infinity"
    ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "a mullvad leaves the relay and the connection to the daemon by default";
    outcome = command_lines node { };
    expectation = [
      "mullvad auto-connect set off"
      "mullvad tunnel set ipv6 on"
      "mullvad anti-censorship set mode auto"
    ];
  }
  {
    name = "a mullvad of an automatic start connects without a reconnection by default";
    outcome = command_lines automatic_node { };
    expectation = [
      "mullvad auto-connect set on"
      "mullvad tunnel set ipv6 on"
      "mullvad anti-censorship set mode auto"
      "mullvad connect"
    ];
  }
  {
    name = "a declared reconnection pauses between the disconnection and the connection";
    outcome = command_lines automatic_node {
      reconnection.pause.milliseconds = 250;
    };
    expectation = [
      "mullvad auto-connect set on"
      "mullvad tunnel set ipv6 on"
      "mullvad anti-censorship set mode auto"
      "mullvad disconnect"
      "sleep 0.25"
      "mullvad connect"
    ];
  }
  {
    name = "a reconnection is refused beside a manual start, which never connects";
    outcome = map reconnection_errors [
      node
      automatic_node
    ];
    expectation = [
      [ "type_mismatch" ]
      [ ]
    ];
  }
  {
    name = "a declared relay and tunnel reach the configuration of the daemon";
    outcome = command_lines node {
      relay = {
        location = {
          country = "se";
          city = "got";
        };
        providers = [
          "31173"
          "DataPacket"
        ];
        ownership = "possession";
        multihop.entry.country = "ch";
      };
      tunnel = {
        internet_protocol_version_6 = false;
        quantum_resistance = true;
        traffic_analysis_defense = false;
        obfuscation = "transmission_control_encapsulation";
      };
    };
    expectation = [
      "mullvad auto-connect set off"
      "mullvad relay set location se got"
      "mullvad relay set provider 31173 DataPacket"
      "mullvad relay set ownership owned"
      "mullvad relay set multihop on"
      "mullvad relay set entry location ch"
      "mullvad tunnel set ipv6 off"
      "mullvad tunnel set quantum-resistant on"
      "mullvad tunnel set daita off"
      "mullvad anti-censorship set mode udp2tcp"
    ];
  }
  {
    name = "an obfuscation of null turns the obfuscation off";
    outcome = command_lines node { tunnel.obfuscation = null; };
    expectation = [
      "mullvad auto-connect set off"
      "mullvad tunnel set ipv6 on"
      "mullvad anti-censorship set mode off"
    ];
  }
  {
    name = "an obfuscation or an ownership that mullvad does not name is refused";
    outcome = map settings_errors [
      { tunnel.obfuscation = "tor"; }
      { relay.ownership = "owned"; }
    ];
    expectation = [
      [ "type_mismatch" ]
      [ "type_mismatch" ]
    ];
  }
  {
    name = "without lockdown a mullvad sets no firewall at the start of the machine";
    outcome = (root_work isolated_outcome).phases.start;
    expectation = [ ];
  }
  {
    name = "a mullvad in lockdown blocks the network from the start until its tunnel connects";
    outcome =
      let
        start_invocation = head (root_work locked_down).phases.start;
      in
      {
        program = baseNameOf start_invocation.program;
        arguments = map argument_text start_invocation.arguments;
      };
    expectation = {
      program = "mullvad-daemon";
      arguments = [ "--initialize-early-boot-firewall" ];
    };
  }
  {
    name = "a mullvad makes its directories and loads tun in the transition";
    outcome = map (invocation: {
      program = baseNameOf invocation.program;
      arguments = map argument_text invocation.arguments;
    }) (root_work isolated_outcome).phases.transition;
    expectation = [
      {
        program = "mkdir";
        arguments = [
          "--parents"
          "/etc/mullvad-vpn"
          "/var/cache/mullvad-vpn"
          "/var/log/mullvad-vpn"
        ];
      }
      {
        program = "modprobe";
        arguments = [ "tun" ];
      }
    ];
  }
  {
    name = "a mullvad offers the program that excludes a command";
    outcome = map program_path (root_work isolated_outcome).privileged_programs;
    expectation = [ "/usr/bin/mullvad-exclude" ];
  }
  {
    name = "a mullvad writes its declared device before its daemon starts";
    outcome = (daemon declared_device).invocation.program;
    expectation = "${device_start}/bin/mullvad-daemon-start";
  }
]

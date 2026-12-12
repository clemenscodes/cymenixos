{ cymenixos, ... }:
let
  inherit (builtins)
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
  filled_settings = filling {
    type = mullvad.settings;
    value = { };
  };
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = mullvad.settings;
        inherit value;
      }
    );
  node = {
    account_file = "/run/secrets/account";
    local_network = "isolation";
    connection.start = "manual";
  };
  implementation_outcome =
    stated_node: name_resolution:
    mullvad.implementation {
      node = stated_node;
      settings = filled_settings;
      dependencies = { inherit name_resolution; };
      contributions = [ ];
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
    dependencies.name_resolution = null;
    contributions = [ ];
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  isolated = implementation null;
  device_file = "/run/secrets/device";
  declared_device = mullvad.implementation {
    inherit node;
    settings = filled_settings // {
      inherit device_file;
    };
    dependencies.name_resolution = null;
    contributions = [ ];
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
      if [ -r "/run/secrets/device" ] && [ "$login_state" = absence ]; then
        install -D --mode 0600 "/run/secrets/device" /etc/mullvad-vpn/device.json
        touch /run/mullvad-vpn-device-placed
        echo "mullvad: the declared device was placed"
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
          value = stated_settings;
        };
        dependencies.name_resolution = null;
        contributions = [ ];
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
          value.reconnection = { };
        };
        dependencies.name_resolution = null;
        contributions = [ ];
        collection = { };
        entries = { };
        manifest = { };
        context = { };
      };
    in
    map (stated_error: stated_error.variant) outcome.errors;
  automatic_node = node // {
    connection.start = "automatic";
  };
  resolved = implementation {
    record_program = "/nix/store/hash-openresolv/bin/resolvconf";
  };
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  receiver_contribution =
    outcome: receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence outcome.contributions)).value;
  services =
    outcome: (receiver_contribution outcome "flavors.startup.init").services;
  daemon = outcome: head (services outcome);
  setup = outcome: elemAt (services outcome) 1;
  hierarchy = outcome: receiver_contribution outcome "flavors.base.hierarchy";
  search_path = outcome: (daemon outcome).invocation.environment.PATH;
  isolated_pattern = "/nix/store/[^:]*-iproute2-[^:]*/bin";
  resolved_pattern = "${isolated_pattern}:/nix/store/hash-openresolv/bin";
  argument_text = argument: argument.text;
  program_path = program: program.path;
in
[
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
    name = "mullvad keeps the local network reachable or blocks it as the port states";
    outcome =
      map
        (
          local_network:
          filter (line: match "mullvad lan .*" line != null) (
            setup_lines (node // { inherit local_network; }) { }
          )
        )
        [
          "access"
          "isolation"
        ];
    expectation = [
      [ "mullvad lan set allow" ]
      [ "mullvad lan set block" ]
    ];
  }
  {
    name = "the local network is no setting of mullvad but of its port";
    outcome = settings_errors { local_network = "access"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a mullvad contributes to the init and to the hierarchy";
    outcome = map receiver_name isolated.contributions;
    expectation = [
      "flavors.startup.init"
      "flavors.base.hierarchy"
      "system.storage.persistence"
    ];
  }
  {
    name = "a mullvad keeps its device and its settings across a renewed root";
    outcome = receiver_contribution isolated "system.storage.persistence";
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
    outcome = map (service: service.name) (services isolated);
    expectation = [
      "mullvad_daemon"
      "mullvad_setup"
    ];
  }
  {
    name = "the daemon of a mullvad starts once the machine has a route and logs no debugging";
    outcome = {
      program = baseNameOf (daemon isolated).invocation.program;
      arguments = map argument_text (daemon isolated).invocation.arguments;
    };
    expectation = {
      program = "mullvad-daemon-start";
      arguments = [ ];
    };
  }
  {
    name = "the daemon of a mullvad finds iproute2 and the resolution";
    outcome = {
      isolated = match isolated_pattern (search_path isolated) != null;
      resolved = match resolved_pattern (search_path resolved) != null;
    };
    expectation = {
      isolated = true;
      resolved = true;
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
    ];
  }
  {
    name = "a mullvad of an automatic start connects without a reconnection by default";
    outcome = command_lines automatic_node { };
    expectation = [
      "mullvad auto-connect set on"
      "mullvad tunnel set ipv6 on"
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
    outcome = (hierarchy isolated).steps.start;
    expectation = [ ];
  }
  {
    name = "a mullvad in lockdown blocks the network from the start until its tunnel connects";
    outcome =
      let
        start_step = head (hierarchy locked_down).steps.start;
      in
      {
        inherit (start_step) name predecessors;
        arguments = map argument_text start_step.invocation.arguments;
      };
    expectation = {
      name = "mullvad_early_firewall";
      predecessors = [ "activation" ];
      arguments = [ "--initialize-early-boot-firewall" ];
    };
  }
  {
    name = "a mullvad makes its directories and loads tun after the activation";
    outcome = map (step: {
      inherit (step) name predecessors;
    }) (hierarchy isolated).steps.transition;
    expectation = [
      {
        name = "mullvad_directories";
        predecessors = [ "activation" ];
      }
      {
        name = "mullvad_tunnel_module";
        predecessors = [ "activation" ];
      }
    ];
  }
  {
    name = "a mullvad offers the program that excludes a command";
    outcome = map program_path (hierarchy isolated).privileged_programs;
    expectation = [ "/usr/bin/mullvad-exclude" ];
  }
  {
    name = "a mullvad places its declared device before its daemon starts";
    outcome = (daemon declared_device).invocation.program;
    expectation = "${device_start}/bin/mullvad-daemon-start";
  }
]

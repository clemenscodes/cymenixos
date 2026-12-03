{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    elemAt
    filter
    head
    match
    readFile
    ;
  inherit (cymenixos) filling type;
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
  isolated = implementation null;
  configuration_pattern = ".*\nwhile ! \"([^\"]*)\"; do\n.*";
  local_network_line =
    local_network:
    let
      outcome = implementation_outcome (node // { inherit local_network; }) null;
      setup_text = readFile (setup outcome).invocation.program;
      configuration_program = head (match configuration_pattern setup_text);
      configuration_text = readFile configuration_program;
    in
    match ".*\n(mullvad lan set [a-z]+)\n.*" configuration_text;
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
    outcome = map local_network_line [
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
    ];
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
    name = "the daemon of a mullvad runs with verbose logs and no timestamps";
    outcome = {
      program = baseNameOf (daemon isolated).invocation.program;
      arguments = map argument_text (daemon isolated).invocation.arguments;
    };
    expectation = {
      program = "mullvad-daemon";
      arguments = [
        "-vv"
        "--disable-stdout-timestamps"
      ];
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
    name = "the setup of a mullvad retries its configuration every minute and rests";
    outcome =
      let
        setup_text = readFile (setup isolated).invocation.program;
        retry_pattern =
          ".*\nwhile ! \"/nix/store/[a-z0-9]+-mullvad-configuration/bin/"
          + "mullvad-configuration\"; do\n  sleep 60\ndone\n"
          + "exec sleep infinity\n+";
      in
      match retry_pattern setup_text;
    expectation = [ ];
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
]

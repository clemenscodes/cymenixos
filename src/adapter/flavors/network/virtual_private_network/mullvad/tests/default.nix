{ core, platform }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    filter
    head
    match
    ;
  inherit (core.module_system) filling type;
  node_path = "flavors/network/virtual_private_network";
  mullvad = platform.tree.nodes.${node_path}.adapters.mullvad;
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
  implementation =
    name_resolution:
    mullvad.implementation {
      node.account_file = "/run/secrets/account";
      settings = filled_settings;
      dependencies = { inherit name_resolution; };
      contributions = [ ];
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  isolated = implementation null;
  resolved = implementation {
    record_program = "/nix/store/hash-openresolv/bin/resolvconf";
  };
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  contribution_of =
    outcome: receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence outcome.contributions)).value;
  services = outcome: (contribution_of outcome "flavors.startup.init").services;
  daemon = outcome: head (services outcome);
  hierarchy = outcome: contribution_of outcome "flavors.base.hierarchy";
  path_of = outcome: (daemon outcome).invocation.environment.PATH;
  isolated_pattern = "/nix/store/[^:]*-iproute2-[^:]*/bin";
  resolved_pattern = "${isolated_pattern}:/nix/store/hash-openresolv/bin";
  argument_text = argument: argument.text;
  program_path = program: program.path;
in
[
  {
    name = "a mullvad isolates the local network and blocks nothing by default";
    outcome = {
      inherit (filled_settings) local_network blocked_content graphical_package;
    };
    expectation = {
      local_network = "isolation";
      blocked_content = [ ];
      graphical_package = null;
    };
  }
  {
    name = "a mullvad with access and blocked content conforms";
    outcome = settings_errors {
      local_network = "access";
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
    name = "an access that the adapter does not name is refused";
    outcome = settings_errors { local_network = "partial"; };
    expectation = [ "type_mismatch" ];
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
      isolated = match isolated_pattern (path_of isolated) != null;
      resolved = match resolved_pattern (path_of resolved) != null;
    };
    expectation = {
      isolated = true;
      resolved = true;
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
]

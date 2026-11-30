{
  core,
  platform,
}:
let
  inherit (builtins)
    derivation
    filter
    head
    match
    ;
  inherit (core.module_system) filling type;
  node = platform.tree.nodes."flavors/hardware/peripherals/scanning";
  inherit (node.adapters) sane;
  backend = derivation {
    name = "backend-1.0";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
  outcome =
    value:
    sane.implementation {
      node = { };
      settings = filling {
        type = sane.settings;
        inherit value;
      };
      contributions = [ ];
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  receiver_match = key: contribution: contribution.receiver.key == key;
  port_key = key: "flavors.(flavor).${key}";
  received_value =
    value: key:
    let
      inherit (outcome value) contributions;
      received = filter (receiver_match (port_key key)) contributions;
    in
    (head received).value;
  store_name = path: head (match "/nix/store/[a-z0-9]+-([^/]*).*" "${path}");
  package_name =
    path:
    let
      name = store_name path;
      versioned = match "(.*)-[0-9][^-]*" name;
    in
    if versioned == null then name else head versioned;
  package_file = path: head (match "/nix/store/[a-z0-9]+-[^/]*(.*)" "${path}");
  argument_text = argument: argument.text;
  hierarchy = value: received_value value "base.hierarchy";
  default_rules = (received_value { } "hardware.devices").rules;
  backend_rules =
    (received_value { backends = [ backend ]; } "hardware.devices").rules;
  lock_step = head (hierarchy { }).steps.transition;
  configuration_path =
    value:
    let
      files = (hierarchy value).configuration_files;
    in
    (head files).source;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = sane.settings;
        inherit value;
      }
    );
in
[
  {
    name = "sane contributes to the devices and to the hierarchy";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome { }).contributions;
    expectation = [
      "flavors.(flavor).hardware.devices"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the devices receive the backends and the network file as rules";
    outcome =
      map package_name
        (received_value { } "hardware.devices").rules.derivations;
    expectation = [
      "sane-backends"
      "net.conf"
    ];
  }
  {
    name = "a backend that a configuration adds joins the packages of rules";
    outcome = map package_name backend_rules.derivations;
    expectation = [
      "sane-backends"
      "net.conf"
      "backend"
    ];
  }
  {
    name = "the devices receive the rule of access to the scanners";
    outcome = map package_name default_rules.files;
    expectation = [ "99-sane.rules" ];
  }
  {
    name = "the hierarchy installs the backends and the configuration of sane";
    outcome = map package_name (hierarchy { }).programs;
    expectation = [
      "sane-backends"
      "sane-config"
    ];
  }
  {
    name = "the hierarchy states the groups of scanners and printers";
    outcome = (hierarchy { }).groups;
    expectation = [
      "scanner"
      "lp"
    ];
  }
  {
    name = "the configuration is the directory /etc/sane.d of its package";
    outcome =
      let
        file = head (hierarchy { }).configuration_files;
      in
      {
        inherit (file) path;
        package = package_name file.source;
        directory = package_file file.source;
      };
    expectation = {
      path = "/etc/sane.d";
      package = "sane-config";
      directory = "/etc/sane.d";
    };
  }
  {
    name = "a backend that a configuration adds changes the configuration";
    outcome =
      configuration_path { } != configuration_path { backends = [ backend ]; };
    expectation = true;
  }
  {
    name = "a session finds the configuration and the libraries of sane";
    outcome = (hierarchy { }).session_variables;
    expectation = [
      {
        name = "SANE_CONFIG_DIR";
        value = "/etc/sane.d";
      }
      {
        name = "LD_LIBRARY_PATH";
        separator = ":";
        value = "/usr/lib/sane";
      }
    ];
  }
  {
    name = "the transition creates the lock directory of the scanner group";
    outcome = {
      inherit (lock_step) name predecessors;
      package = package_name lock_step.invocation.program;
      file = package_file lock_step.invocation.program;
      arguments = map argument_text lock_step.invocation.arguments;
    };
    expectation = {
      name = "scanner_locks";
      predecessors = [
        "activation"
        "lock_directory"
      ];
      package = "coreutils";
      file = "/bin/install";
      arguments = [
        "--directory"
        "--group=scanner"
        "--mode=0770"
        "/var/lock/sane"
      ];
    };
  }
  {
    name = "a backend that is a text is refused";
    outcome = setting_variants { backends = [ "hpaio" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that sane does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]

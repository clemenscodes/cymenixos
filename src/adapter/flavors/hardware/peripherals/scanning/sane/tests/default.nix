{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    derivation
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/scanning";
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
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  received_value =
    value: channel: head (outcome value).interface.realization.${channel};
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
  root_work = value: received_value value "root";
  default_rules = (received_value { } "devices").rules;
  backend_rules = (received_value { backends = [ backend ]; } "devices").rules;
  lock_invocation = head (root_work { }).phases.transition;
  configuration_path =
    value:
    let
      files = (root_work value).configuration_files;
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
    name = "sane offers its realization in the channels devices and root";
    outcome = attrNames (outcome { }).interface.realization;
    expectation = [
      "devices"
      "root"
    ];
  }
  {
    name = "the devices receive the backends and the network file as rules";
    outcome = map package_name (received_value { } "devices").rules.derivations;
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
    name = "the root installs the backends and the configuration of sane";
    outcome = map package_name (root_work { }).programs;
    expectation = [
      "sane-backends"
      "sane-config"
    ];
  }
  {
    name = "the root states the groups of scanners and printers";
    outcome = (root_work { }).groups;
    expectation = [
      "scanner"
      "lp"
    ];
  }
  {
    name = "the configuration is the directory /etc/sane.d of its package";
    outcome =
      let
        file = head (root_work { }).configuration_files;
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
    outcome = (root_work { }).session_variables;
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
      package = package_name lock_invocation.program;
      file = package_file lock_invocation.program;
      arguments = map argument_text lock_invocation.arguments;
    };
    expectation = {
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

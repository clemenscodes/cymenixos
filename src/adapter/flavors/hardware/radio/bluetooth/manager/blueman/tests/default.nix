{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    derivation
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/radio/bluetooth/manager";
  inherit (node.adapters) blueman;
  manager = derivation {
    name = "manager-1.0";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
  outcome =
    value:
    blueman.implementation {
      node = { };
      settings = filling {
        type = blueman.settings;
        inherit value;
      };
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  managed_outcome = outcome { package = manager; };
  outcome_value =
    implementation: channel: head implementation.interface.realization.${channel};
  received_value = outcome_value managed_outcome;
  default_programs = (outcome_value (outcome { }) "root").programs;
  store_name = path: head (match "/nix/store/[a-z0-9]+-([^/]*).*" "${path}");
  package_name =
    path:
    let
      name = store_name path;
      version_match = match "(.*)-[0-9][^-]*" name;
    in
    if version_match == null then name else head version_match;
  package_file = path: head (match "/nix/store/[a-z0-9]+-[^/]*(.*)" "${path}");
  argument_text = argument: argument.text;
  service_summary = service: {
    inherit (service) name;
    package = package_name service.invocation.program;
    file = package_file service.invocation.program;
    arguments = map argument_text service.invocation.arguments;
  };
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = blueman.settings;
        inherit value;
      }
    );
in
[
  {
    name = "blueman offers its realization in four channels of the flavor";
    outcome = attrNames (outcome { }).interface.realization;
    expectation = [
      "authorization"
      "bus"
      "root"
      "services"
    ];
  }
  {
    name = "blueman runs its mechanism as a service without a time to end";
    outcome = map service_summary (received_value "services").services;
    expectation = [
      {
        name = "bluetooth_manager";
        package = "manager";
        file = "/libexec/blueman-mechanism";
        arguments = [ "--stop-timer" ];
      }
    ];
  }
  {
    name = "blueman is a policy of the authorization and of the message bus";
    outcome = {
      authorization = map package_name (received_value "authorization").providers;
      message_bus = map package_name (received_value "bus").providers;
    };
    expectation = {
      authorization = [ "manager" ];
      message_bus = [ "manager" ];
    };
  }
  {
    name = "the root installs blueman";
    outcome = map package_name (received_value "root").programs;
    expectation = [ "manager" ];
  }
  {
    name = "the default package of blueman is that of nixpkgs";
    outcome = map package_name default_programs;
    expectation = [ "blueman" ];
  }
  {
    name = "a package of blueman that is a text is refused";
    outcome = setting_variants { package = "blueman"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that blueman does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]

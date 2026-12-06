{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    filter
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/processor/thermal_management";
  inherit (node.adapters) thermald;
  settings = filling {
    type = thermald.settings;
    value = { };
  };
  outcome = thermald.implementation {
    node = { };
    inherit settings;
    contributions = [ ];
    dependencies = { };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  receiver_key = contribution: contribution.receiver.key;
  receiver_match = key: contribution: receiver_key contribution == key;
  port_key = key: "flavors.(flavor).${key}";
  received_value =
    key:
    let
      matches = filter (receiver_match (port_key key)) outcome.contributions;
    in
    (head matches).value;
  store_parts =
    path: match "/nix/store/[a-z0-9]+-(.*)-[0-9][^/-]*(/.*)?" "${path}";
  package_name = path: head (store_parts path);
  package_file = path: elemAt (store_parts path) 1;
  argument_text = argument: argument.text;
  service = head (received_value "startup.init").services;
  message_bus = received_value "services.message_bus";
  hierarchy = received_value "base.hierarchy";
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = thermald.settings;
        inherit value;
      }
    );
in
[
  {
    name = "thermald contributes to the init, the bus and the hierarchy";
    outcome = map receiver_key outcome.contributions;
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).services.message_bus"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "thermald runs as the service thermald";
    outcome = service.name;
    expectation = "thermald";
  }
  {
    name = "thermald stays in the foreground and listens on the message bus";
    outcome = map argument_text service.invocation.arguments;
    expectation = [
      "--no-daemon"
      "--dbus-enable"
    ];
  }
  {
    name = "the service of thermald starts the daemon of the package thermald";
    outcome = {
      package = package_name service.invocation.program;
      file = package_file service.invocation.program;
    };
    expectation = {
      package = "thermald";
      file = "/sbin/thermald";
    };
  }
  {
    name = "the message bus receives the policies of the same package";
    outcome = map package_name message_bus.providers;
    expectation = [ "thermald" ];
  }
  {
    name = "the hierarchy installs the program thermald";
    outcome = map package_name hierarchy.programs;
    expectation = [ "thermald" ];
  }
  {
    name = "a setting of thermald is refused because it declares none";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "thermald starts only once the system bus runs, whose name it takes";
    outcome = map (port: port.key) service.dependencies;
    expectation = [ "flavors.(flavor).services.message_bus" ];
  }
]

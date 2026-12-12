{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    head
    parseDrvName
    ;
  inherit (cymenixos) filling type;
  priority = cymenixos.tree.nodes."flavors/security/realtime_priority";
  inherit (priority.adapters) rtkit;
  filled_node =
    value:
    filling {
      type = priority.port.settings;
      inherit value;
    };
  yielded =
    value:
    rtkit.implementation {
      node = filled_node value;
      settings = { };
      contributions = [ ];
    };
  defaults = yielded { };
  receiver_key = contribution: contribution.receiver.key;
  receiving = key: contribution: receiver_key contribution == key;
  contributed =
    value: key:
    let
      stated = yielded value;
      received = filter (receiving key) stated.contributions;
    in
    (head received).value;
  init_key = "flavors.(flavor).startup.init";
  init = contributed { } init_key;
  bus = contributed { } "flavors.(flavor).services.message_bus";
  authorization = contributed { } "flavors.(flavor).security.authorization";
  hierarchy = contributed { } "flavors.(flavor).base.hierarchy";
  package_name = package: (parseDrvName package.name).name;
  service_name = service: service.name;
  argument_text = argument: argument.text;
  error_path = stated_error: stated_error.path;
  daemon_arguments =
    value:
    let
      service = head (contributed value init_key).services;
    in
    map argument_text service.invocation.arguments;
  error_texts = value: map cymenixos.error.description (yielded value).errors;
in
[
  {
    name = "rtkit declares no settings of its own";
    outcome = rtkit.settings.fields;
    expectation = { };
  }
  {
    name = "an empty value conforms to the settings of rtkit";
    outcome = type.errors {
      type = rtkit.settings;
      value = { };
    };
    expectation = [ ];
  }
  {
    name = "rtkit depends on no port";
    outcome = rtkit.dependencies;
    expectation = { };
  }
  {
    name = "rtkit contributes to the init, the bus, the authorization and the hierarchy";
    outcome = map receiver_key defaults.contributions;
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).services.message_bus"
      "flavors.(flavor).security.authorization"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the authorization receives the actions of rtkit";
    outcome = map package_name authorization.providers;
    expectation = [ "rtkit" ];
  }
  {
    name = "rtkit realizes the use of realtime scheduling through its actions of polkit";
    outcome = authorization.realizations;
    expectation = [
      {
        resource_name = "realtime_scheduling";
        actions = [ "use" ];
        action_identities = [
          "org.freedesktop.RealtimeKit1.acquire-real-time"
          "org.freedesktop.RealtimeKit1.acquire-high-priority"
        ];
      }
    ];
  }
  {
    name = "rtkit is a service of the init named rtkit";
    outcome = map service_name init.services;
    expectation = [ "rtkit" ];
  }
  {
    name = "the daemon grants a ceiling of 20 and runs at 21 by default";
    outcome = daemon_arguments { };
    expectation = [
      "--stderr"
      "--max-realtime-priority=20"
      "--our-realtime-priority=21"
      "--rttime-usec-max=200000"
    ];
  }
  {
    name = "the daemon follows the ceiling and the time bound of its node";
    outcome = daemon_arguments {
      ceiling = 70;
      time_bound.milliseconds = 50;
    };
    expectation = [
      "--stderr"
      "--max-realtime-priority=70"
      "--our-realtime-priority=71"
      "--rttime-usec-max=50000"
    ];
  }
  {
    name = "the interface of rtkit is the ceiling and the time bound";
    outcome =
      (yielded {
        ceiling = 30;
        time_bound.milliseconds = 100;
      }).interface;
    expectation = {
      ceiling = 30;
      time_bound.milliseconds = 100;
    };
  }
  {
    name = "the highest ceiling rtkit realizes is 98";
    outcome = error_texts { ceiling = 98; };
    expectation = [ ];
  }
  {
    name = "a ceiling of 99 leaves the daemon no priority above it";
    outcome = error_texts { ceiling = 99; };
    expectation = [
      (
        "ceiling: expected a ceiling from 1 to 98, below the priority of "
        + "rtkit itself, found the ceiling 99"
      )
    ];
  }
  {
    name = "a ceiling of 0 is no realtime priority";
    outcome = map error_path (yielded { ceiling = 0; }).errors;
    expectation = [ [ "ceiling" ] ];
  }
  {
    name = "a time bound of no millisecond is refused";
    outcome = error_texts { time_bound.milliseconds = 0; };
    expectation = [
      (
        "time_bound.milliseconds: expected a time bound of at least one "
        + "millisecond, found a time bound of 0 milliseconds"
      )
    ];
  }
  {
    name = "the bus receives the policy of rtkit";
    outcome = map package_name bus.providers;
    expectation = [ "rtkit" ];
  }
  {
    name = "the hierarchy receives the program and the account of rtkit";
    outcome = {
      programs = map package_name hierarchy.programs;
      inherit (hierarchy) service_accounts;
    };
    expectation = {
      programs = [ "rtkit" ];
      service_accounts = [ { name = "rtkit"; } ];
    };
  }
  {
    name = "rtkit starts only once the services of the bus of the system are ready";
    outcome =
      let
        service = head init.services;
      in
      {
        dependencies = map (port: port.key) service.dependencies;
        inherit (service.invocation) program;
      };
    expectation = {
      dependencies = [ "flavors.(flavor).services.message_bus" ];
      program = "${cymenixos.packages.rtkit}/libexec/rtkit-daemon";
    };
  }
]

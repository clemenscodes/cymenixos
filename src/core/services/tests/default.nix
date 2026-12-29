{ core }:
let
  inherit (builtins) attrNames map;
  inherit (core.services) structures;
  inherit (structures) work;
  inherit (core.module_system) filling type;
  daemon = {
    name = "daemon";
    invocation = core.process.invocation "/usr/bin/daemon" [ ];
  };
  service_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = structures.service;
        inherit value;
      }
    );
  readiness_descriptions =
    readiness:
    map core.error.description (
      type.specification_errors {
        type = structures.service;
        value = daemon // {
          inherit readiness;
        };
      }
    );
  probe = core.process.invocation "/usr/bin/test" [ "-S" ];
  bus_port = core.module_system.port {
    adapters = core.module_system.cardinality.optional;
    adapter_cost = null;
  };
in
[
  {
    name = "a service depends on a port by its value";
    outcome = service_errors (daemon // { dependencies = [ bus_port ]; });
    expectation = [ ];
  }
  {
    name = "a service never depends on a port by its key";
    outcome = service_errors (
      daemon // { dependencies = [ "flavors.(flavor).services.message_bus" ]; }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a readiness of a probe that states its probe conforms";
    outcome = readiness_descriptions {
      variant = "probe";
      inherit probe;
    };
    expectation = [ ];
  }
  {
    name = "a readiness of a probe without its probe is an error";
    outcome = readiness_descriptions { variant = "probe"; };
    expectation = [
      ("readiness.probe: service readiness of variant probe requires this " + "field")
    ];
  }
  {
    name = "a probe beside a readiness of its execution is an error";
    outcome = readiness_descriptions { inherit probe; };
    expectation = [
      (
        "readiness.probe: service readiness of variant execution admits "
        + "nothing here"
      )
    ];
  }
  {
    name = "a readiness of a bus name that states its name conforms";
    outcome = readiness_descriptions {
      variant = "bus_name";
      bus_name = "org.freedesktop.login1";
    };
    expectation = [ ];
  }
  {
    name = "a readiness of a bus name without its name is an error";
    outcome = readiness_descriptions { variant = "bus_name"; };
    expectation = [
      (
        "readiness.bus_name: service readiness of variant bus_name requires this "
        + "field"
      )
    ];
  }
  {
    name = "a bus name beside a readiness of a probe is an error";
    outcome = readiness_descriptions {
      variant = "probe";
      inherit probe;
      bus_name = "org.freedesktop.login1";
    };
    expectation = [
      (
        "readiness.bus_name: service readiness of variant probe admits "
        + "nothing here"
      )
    ];
  }
  {
    name =
      "the init receives the services, the probes and the phases of the start"
      + " and of the shutdown";
    outcome = attrNames work.system.fields;
    expectation = [
      "phases"
      "probes"
      "services"
    ];
  }
  {
    name = "the init receives the probe of a bus name, none by default";
    outcome =
      (filling {
        type = work.system;
        value = { };
      }).probes;
    expectation.bus_name = null;
  }
  {
    name =
      "a service is a name, an invocation, its log, its dependencies, its awaited ports "
      + "the paths it needs and its readiness";
    outcome = attrNames structures.service.fields;
    expectation = [
      "awaited_ports"
      "dependencies"
      "invocation"
      "log"
      "name"
      "paths"
      "readiness"
    ];
  }
  {
    name = "a service that states no log retains none";
    outcome =
      (filling {
        type = structures.service;
        value = daemon;
      }).log;
    expectation = null;
  }
  {
    name = "a service with the name of its log conforms";
    outcome = service_errors (daemon // { log.name = "daemon"; });
    expectation = [ ];
  }
  {
    name = "the log of a service without its name misses a field";
    outcome = service_errors (daemon // { log = { }; });
    expectation = [ "field_absence" ];
  }
  {
    name = "the name of a log that is a list is no text";
    outcome = service_errors (daemon // { log.name = [ "daemon" ]; });
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the device manager receives its rules as files and as derivations";
    outcome = attrNames work.device.fields.rules.type.fields;
    expectation = [
      "derivations"
      "files"
    ];
  }
  {
    name = "the access to the devices of a kind names no account by default";
    outcome =
      (filling {
        type = work.device;
        value.access = [ { kind_name = "audio"; } ];
      }).access;
    expectation = [
      {
        kind_name = "audio";
        accounts = [ ];
      }
    ];
  }
  {
    name =
      "the services of an account start at its login "
      + "or with its graphical session";
    outcome =
      (filling {
        type = work.account;
        value = { };
      }).services;
    expectation = {
      graphical_session = [ ];
      login = [ ];
    };
  }
]

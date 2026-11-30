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
in
[
  {
    name = "the init receives the services and the steps of the start";
    outcome = attrNames work.system.fields;
    expectation = [
      "services"
      "start_steps"
    ];
  }
  {
    name = "a service is a name, an invocation and its log";
    outcome = attrNames structures.service.fields;
    expectation = [
      "invocation"
      "log"
      "name"
    ];
  }
  {
    name = "a service that states no log keeps none";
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

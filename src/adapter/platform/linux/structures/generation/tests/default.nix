{ core, platform }:
let
  inherit (builtins) attrNames length;
  inherit (core.module_system) filling type;
  inherit (platform.structures.generation)
    activation_work
    privileged_program
    service_account
    configuration_file
    ;
  newuidmap = {
    path = "/usr/bin/newuidmap";
    source = "/nix/store/a-shadow/bin/newuidmap";
  };
  filled_program = filling {
    type = privileged_program;
    value = newuidmap;
  };
  capability_errors = type.errors {
    type = privileged_program;
    value = newuidmap // {
      capabilities = 1;
    };
  };
in
[
  {
    name = "the hierarchy receives the work of the activation of every port";
    outcome = attrNames activation_work.fields;
    expectation = [
      "accounts"
      "configuration_files"
      "directories"
      "graphical_session_programs"
      "groups"
      "host_names"
      "links"
      "memberships"
      "package_outputs"
      "privileged_programs"
      "program_caches"
      "programs"
      "service_accounts"
      "session_variables"
      "steps"
    ];
  }
  {
    name = "the steps of an activation are those of the core";
    outcome =
      (filling {
        type = activation_work;
        value = { };
      }).steps;
    expectation = {
      preparation = [ ];
      start = [ ];
      transition = [ ];
      completion = [ ];
      provisioning = [ ];
      boot = [ ];
      signature = [ ];
    };
  }
  {
    name = "the host names of an activation are its sources and its tables";
    outcome =
      (filling {
        type = activation_work;
        value = { };
      }).host_names;
    expectation = {
      sources = [ ];
      tables = [ ];
    };
  }
  {
    name = "a membership names its group and its account";
    outcome = attrNames activation_work.fields.memberships.type.element.fields;
    expectation = [
      "account"
      "group"
    ];
  }
  {
    name = "a privileged program is setuid and names no capabilities by default";
    outcome = {
      inherit (filled_program) mode capabilities;
    };
    expectation = {
      mode = "4755";
      capabilities = null;
    };
  }
  {
    name = "a privileged program refuses capabilities that are no text";
    outcome = length capability_errors;
    expectation = 1;
  }
  {
    name = "a service account lives in /var/empty by default";
    outcome =
      (filling {
        type = service_account;
        value.name = "polkituser";
      }).home;
    expectation = "/var/empty";
  }
  {
    name = "a configuration file is readable by everyone by default";
    outcome =
      (filling {
        type = configuration_file;
        value = {
          path = "/etc/hosts";
          source = "/nix/store/a-hosts";
        };
      }).mode;
    expectation = "0644";
  }
]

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
    name = "the root of a flavor receives the work of the activation of every port";
    outcome = attrNames activation_work.fields;
    expectation = [
      "accounts"
      "command"
      "configuration_files"
      "directories"
      "graphical_session_programs"
      "groups"
      "host_names"
      "links"
      "memberships"
      "mounts"
      "package_outputs"
      "phases"
      "privileged_programs"
      "program_caches"
      "programs"
      "required_paths"
      "service_accounts"
      "session_variables"
    ];
  }
  {
    name = "the phases of an activation are those of the core";
    outcome =
      (filling {
        type = activation_work;
        value = { };
      }).phases;
    expectation = {
      rescue = [ ];
      access = [ ];
      preparation = [ ];
      start = [ ];
      transition = [ ];
      home_activation = [ ];
      completion = [ ];
      release = [ ];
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
    name = "a mount of an activation names its mount point and its invocations";
    outcome = attrNames activation_work.fields.mounts.type.element.fields;
    expectation = [
      "invocations"
      "mount_point"
    ];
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

{ core }:
let
  inherit (builtins) attrNames;
  inherit (core) generation process;
  inherit (core.module_system) type;
  inherit (generation.structures) account_record privileged_program;
  root_mount = process.invocation "/bin/mount" [ "/dev/vda" ];
  step_errors = type.errors {
    type = process.structures.step;
    value = process.step "root" (process.invocation "/bin/mount" [ ]) { };
  };
in
[
  {
    name = "an account of the core is its name alone";
    outcome = attrNames account_record.fields;
    expectation = [ "name" ];
  }
  {
    name = "a privileged program of the core is its path and its source";
    outcome = attrNames privileged_program.fields;
    expectation = [
      "path"
      "source"
    ];
  }
  {
    name = "a step states its name, its invocation and its declaration";
    outcome = process.step "root" root_mount { predecessors = [ "devices" ]; };
    expectation = {
      name = "root";
      invocation = {
        program = "/bin/mount";
        arguments = [
          {
            variant = "text";
            text = "/dev/vda";
          }
        ];
      };
      predecessors = [ "devices" ];
    };
  }
  {
    name = "a step conforms to the structure of a step";
    outcome = step_errors;
    expectation = [ ];
  }
  {
    name = "a record of the manifest names its instance by its dotted path";
    outcome =
      (generation.manifest_record {
        path = [
          "flavors"
          "console"
          "startup"
          "kernel"
        ];
        adapter_name = "linux";
        digest = "a";
        adapter_cost = "reboot";
        setting_costs = { };
      }).instance_path;
    expectation = "flavors.console.startup.kernel";
  }
]

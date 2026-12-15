{ core }:
let
  inherit (builtins) attrNames;
  inherit (core) generation process;
  inherit (core.module_system) type;
  inherit (generation.structures) account_record privileged_program;
  phase_errors = type.errors {
    type = generation.structures.activation_phases;
    value.start = [ (process.invocation "/bin/mount" [ "/dev/vda" ]) ];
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
    name = "every phase of an activation is a list of invocations";
    outcome = attrNames generation.structures.activation_phases.fields;
    expectation = [
      "access"
      "boot"
      "completion"
      "home_activation"
      "preparation"
      "provisioning"
      "release"
      "rescue"
      "signature"
      "start"
      "transition"
    ];
  }
  {
    name = "a phase of invocations conforms to the structure of the phases";
    outcome = phase_errors;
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

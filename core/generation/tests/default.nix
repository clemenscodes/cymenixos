{core}: let
  inherit (core) composition generation hardware identity login process services startup storage;
  domain = composition {
    machine_extensions = [
      startup.extension
      services.extension
      storage.extension
      identity.extension
      hardware.extension
      generation.extension
    ];
  };
in [
  {
    name = "the extensions of the concepts compose the machine without declaration errors";
    outcome = domain.declaration_errors;
    expectation = [];
  }
  {
    name = "the machine gains its startup, services, storage, identity, hardware and generation";
    outcome = builtins.attrNames domain.machine.fields;
    expectation = ["accounts" "authorization" "generation" "hardware" "identity" "services" "startup" "storage"];
  }
  {
    name = "the generation depends on the kernel, the initramfs, the service manager and the bootloader";
    outcome = builtins.attrNames generation.ports.generation.dependencies;
    expectation = ["bootloader" "initramfs" "kernel" "service_manager"];
  }
  {
    name = "a step of a process states its name, its invocation and its declaration";
    outcome = process.step "root" (process.invocation "/bin/mount" ["/dev/vda"]) {predecessors = ["devices"];};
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
      predecessors = ["devices"];
    };
  }
  {
    name = "an account gains its login through an extension of the account";
    outcome = builtins.attrNames (composition {account_extensions = [login.extension];}).account.fields;
    expectation = ["environment" "login"];
  }
  {
    name = "a program service is a plan with its name, its steps, its handoff and its rescue";
    outcome = builtins.attrNames services.ports.program_service.settings.fields;
    expectation = ["handoff" "name" "rescue" "steps"];
  }
  {
    name = "a step conforms to the structure of a step";
    outcome = core.module_system.type.errors {
      type = process.structures.step;
      value = process.step "root" (process.invocation "/bin/mount" []) {};
    };
    expectation = [];
  }
]

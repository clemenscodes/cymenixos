{ core }:
let
  inherit (builtins) elemAt head;
  inherit (core) authentication;
  inherit (core.module_system) cost port;
  factors_port = port { adapter_cost = cost.activation; } // {
    key = "system.storage.unlocking.factors.(factor)";
  };
  receiver = port { adapter_cost = cost.reboot; };
  ports = {
    system.storage.unlocking = port { adapter_cost = cost.installation; } // {
      factors = factors_port;
    };
    flavors = {
      startup = {
        initramfs = receiver;
        kernel = receiver;
      };
      base.hierarchy = receiver;
    };
  };
  lib = {
    optional = condition: element: if condition then [ element ] else [ ];
    optionals = condition: elements: if condition then elements else [ ];
  };
  packages = {
    inherit lib;
    cryptsetup = {
      bin = "/cryptsetup";
      outPath = "/cryptsetup";
    };
    coreutils = "/coreutils";
  };
  plan_file.executable = name: plan: "${name} ${(head plan.steps).name}";
  cryptsetup = import ../. {
    inherit
      core
      ports
      packages
      plan_file
      ;
  };
  identifier = "5f39a1fb-7219-4124-8f2e-f5ee1ed3e2ca";
  outcome =
    policy: recovery:
    cryptsetup.implementation {
      node = { inherit policy recovery; };
      settings = {
        cipher_modules = [ "xts" ];
        discard_requests = "refusal";
      };
      dependencies.factors = {
        key.key = {
          origin = "file";
          path = "/luks.key";
        };
        phrase.key = {
          origin = "console";
          path = null;
        };
      };
      contributions = [
        {
          partitions = [
            {
              pool = "system";
              partition = "vault";
              inherit identifier;
            }
          ];
        }
      ];
    };
  key_policy = authentication.factor "key";
  conjunction = authentication.conjunction [
    key_policy
    (authentication.factor "phrase")
  ];
  step_order = step: {
    inherit (step) name;
    predecessors = step.predecessors or [ ];
  };
  error_place = entry: { inherit (entry) variant path; };
  early_steps =
    policy: recovery:
    (elemAt (outcome policy recovery).contributions 2).value.steps.block_device;
in
[
  {
    name = "an encrypted partition opens as /dev/mapper/<pool>-<partition>";
    outcome = (outcome key_policy null).interface;
    expectation.devices.${identifier} = {
      path = "/dev/mapper/system-vault";
      step = "unlocking system-vault";
    };
  }
  {
    name = "the unlocking waits for its device and for the directory of locks";
    outcome = map step_order (early_steps key_policy null);
    expectation = [
      {
        name = "unlocking locks";
        predecessors = [ ];
      }
      {
        name = "unlocking system-vault device";
        predecessors = [
          "modules"
          "device_preparation"
          "console"
        ];
      }
      {
        name = "unlocking system-vault";
        predecessors = [
          "unlocking system-vault device"
          "unlocking locks"
        ];
      }
    ];
  }
  {
    name = "the factors of the policy come first, those of the recovery after";
    outcome =
      (elemAt (early_steps key_policy (authentication.factor "phrase")) 2)
      .invocation.program;
    expectation = "unlock-system-vault key";
  }
  {
    name = "a single factor with a key file opens the partition with that file";
    outcome =
      map (argument: argument.text)
        (elemAt (early_steps key_policy null) 2).invocation.arguments;
    expectation = [
      "open"
      "--type"
      "luks"
      "--key-file"
      "/luks.key"
      "/dev/disk/by-partuuid/${identifier}"
      "system-vault"
    ];
  }
  {
    name = "a factor that is no entry of the factors is an entry absence";
    outcome = (outcome (authentication.factor "token") null).errors;
    expectation = [
      {
        variant = "entry_absence";
        path = [
          "policy"
          "factor"
        ];
        key = "system.storage.unlocking.factors.(factor)";
        entry_name = "token";
      }
    ];
  }
  {
    name = "a conjunction is a policy cryptsetup cannot realize";
    outcome = map error_place (outcome conjunction null).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "policy" ];
      }
    ];
  }
]

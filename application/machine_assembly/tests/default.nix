{core}: let
  inherit (core) authentication permission;
  machine_assembly = import ../. {inherit core;};
  fixture = import ./fixture {inherit core;};
  inherit (fixture) alice_public audio docker domain grub machine_authority neovim passphrase zed;
  desktop = permission.role "desktop" [
    (permission.grant audio ["use"] {condition = permission.condition.presence;})
  ];
  administration = permission.role "administration" [
    (permission.grant machine_authority ["act"] {
      condition = permission.condition.conjunction [
        permission.condition.origin_seat
        (permission.condition.authentication (authentication.factor (passphrase {})))
      ];
      acknowledgement = permission.acknowledgement.machine_authority;
    })
  ];
  complete_configuration = {
    bootloader = grub {};
    accounts = {
      clemens.environment = {
        text_editors = [(zed {}) (neovim {})];
        default_text_editor = neovim {};
      };
      alice = {};
    };
    authorization.accounts.clemens = {
      roles = [desktop administration];
      grants = [(permission.grant docker ["administer"] {acknowledgement = permission.acknowledgement.machine_authority;})];
    };
  };
  outcome = configuration:
    machine_assembly {
      inherit domain configuration;
    };
  complete_outcome = outcome complete_configuration;
  manifest_summary = manifest:
    map (entry: {
      inherit (entry) port_name adapter_name paths;
    })
    manifest;
in [
  {
    name = "a complete machine assembles without errors";
    outcome = complete_outcome.errors;
    expectation = [];
  }
  {
    name = "the machine assembles its own ports and the factors of its grants, and no selection of an environment";
    outcome = manifest_summary complete_outcome.machine.manifest;
    expectation = [
      {
        port_name = "authentication.factor";
        adapter_name = "passphrase";
        paths = [["authorization" "accounts" "clemens" "roles" 1 "grants" 0 "condition" "conditions" 1 "policy" "factor"]];
      }
      {
        port_name = "startup.bootloader";
        adapter_name = "grub_bios";
        paths = [["bootloader"]];
      }
    ];
  }
  {
    name = "an environment the machine declares assembles as a configuration of its own account";
    outcome = manifest_summary complete_outcome.environments.clemens.manifest;
    expectation = [
      {
        port_name = "environment.text_editor";
        adapter_name = "neovim";
        paths = [["default_text_editor"] ["text_editors" 1]];
      }
      {
        port_name = "environment.text_editor";
        adapter_name = "zed";
        paths = [["text_editors" 0]];
      }
    ];
  }
  {
    name = "an account without an environment owns it, so the machine assembles none for it";
    outcome = builtins.attrNames complete_outcome.environments;
    expectation = ["clemens"];
  }
  {
    name = "alice cannot state a bootloader, because her environment has no such field";
    outcome = (outcome (complete_configuration // {accounts.alice.environment.bootloader = grub {};})).errors;
    expectation = [
      {
        variant = "unknown_field";
        path = ["accounts" "alice" "environment" "bootloader"];
        structure_name = "environment";
      }
    ];
  }
  {
    name = "a default text editor that is not among the text editors is a membership absence";
    outcome =
      (outcome (complete_configuration
        // {
          accounts.clemens.environment = {
            text_editors = [(zed {})];
            default_text_editor = neovim {};
          };
        })).errors;
    expectation = [
      {
        variant = "membership_absence";
        path = ["accounts" "clemens" "environment" "default_text_editor"];
        collection_name = "text_editors";
      }
    ];
  }
  {
    name = "a grant of an escalation without its acknowledgement is an acknowledgement absence";
    outcome = (outcome (complete_configuration // {authorization.accounts.clemens.grants = [(permission.grant docker ["administer"] {})];})).errors;
    expectation = [
      {
        variant = "acknowledgement_absence";
        path = ["authorization" "accounts" "clemens" "grants" 0 "actions" 0];
        kind_name = "container_engine";
        action_name = "administer";
      }
    ];
  }
  {
    name = "an environment the machine declares grants only what its account owns";
    outcome =
      (outcome (complete_configuration
        // {
          accounts.clemens.environment = {
            authorization.accounts.alice.grants = [(permission.grant audio ["use"] {})];
          };
        })).errors;
    expectation = [
      {
        variant = "ownership_mismatch";
        path = ["accounts" "clemens" "environment" "authorization" "accounts" "alice" "grants" 0 "resource"];
        resource_name = "audio";
        owner = {variant = "machine";};
        account_name = "clemens";
      }
    ];
  }
  {
    name = "alice may grant bob a tree of files she owns";
    outcome =
      (outcome (complete_configuration
        // {
          accounts.alice.environment.authorization.accounts.bob.grants = [(permission.grant alice_public ["read"] {})];
        })).errors;
    expectation = [];
  }
]

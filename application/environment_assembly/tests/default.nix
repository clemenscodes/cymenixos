{core}: let
  inherit (core) permission;
  environment_assembly = import ../. {inherit core;};
  fixture = import ../../machine_assembly/tests/fixture {inherit core;};
  inherit (fixture) alice_public audio domain zed;
  outcome = configuration:
    environment_assembly {
      inherit domain configuration;
      account_name = "alice";
    };
in [
  {
    name = "alice assembles the environment she owns";
    outcome = map (entry: entry.adapter_name) (outcome {text_editors = [(zed {})];}).manifest;
    expectation = ["zed"];
  }
  {
    name = "alice grants bob a tree of files she owns";
    outcome = (outcome {authorization.accounts.bob.grants = [(permission.grant alice_public ["read" "write"] {})];}).errors;
    expectation = [];
  }
  {
    name = "alice grants nothing of the machine";
    outcome = (outcome {authorization.accounts.bob.grants = [(permission.grant audio ["use"] {})];}).errors;
    expectation = [
      {
        variant = "ownership_mismatch";
        path = ["authorization" "accounts" "bob" "grants" 0 "resource"];
        resource_name = "audio";
        owner = {variant = "machine";};
        account_name = "alice";
      }
    ];
  }
]

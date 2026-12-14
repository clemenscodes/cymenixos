{ core }:
let
  inherit (builtins) attrNames mapAttrs typeOf;
  concept_types = mapAttrs (_: typeOf) core;
  module_system_names = attrNames core.module_system;
  invocation = core.process.invocation "/mount" [ "--all" ];
in
[
  {
    name = "the core gathers the module system and twenty concepts";
    outcome = attrNames core;
    expectation = [
      "appearance"
      "applications"
      "authentication"
      "authority"
      "composition"
      "concern"
      "desktop"
      "error"
      "generation"
      "input"
      "login"
      "module_system"
      "network"
      "permission"
      "process"
      "region"
      "secrets"
      "security"
      "services"
      "startup"
      "storage"
    ];
  }
  {
    name = "every concept of the core is a set, and the composition and the concern functions";
    outcome = concept_types;
    expectation = {
      appearance = "set";
      applications = "set";
      authentication = "set";
      authority = "set";
      composition = "lambda";
      concern = "lambda";
      desktop = "set";
      error = "set";
      generation = "set";
      input = "set";
      login = "set";
      module_system = "set";
      network = "set";
      permission = "set";
      process = "set";
      region = "set";
      secrets = "set";
      security = "set";
      services = "set";
      startup = "set";
      storage = "set";
    };
  }
  {
    name = "the module system of the core states its concepts as directories";
    outcome = module_system_names;
    expectation = [
      "adapter"
      "cardinality"
      "configuration"
      "cost"
      "dependency"
      "error"
      "family"
      "filling"
      "marker"
      "overlay"
      "port"
      "record"
      "recursion"
      "reference"
      "selection"
      "structure"
      "table"
      "tree"
      "type"
    ];
  }
  {
    name = "the error of the core describes an error of the module system";
    outcome = core.error.description (
      core.module_system.error.absence.node {
        path = [
          "a"
          "b"
        ];
        key = "k";
      }
    );
    expectation = "a.b: port k required, no node of it";
  }
  {
    name = "an invocation of the process is plain data with its program and its arguments";
    outcome = {
      inherit (invocation) program;
      arguments = map (argument: argument.text) invocation.arguments;
    };
    expectation = {
      program = "/mount";
      arguments = [ "--all" ];
    };
  }
]

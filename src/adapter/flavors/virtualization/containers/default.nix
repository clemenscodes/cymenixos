{ cymenixos, ... }:
let
  inherit (builtins) attrNames concatMap;
  inherit (cymenixos)
    authority
    cost
    error
    port
    presence
    process
    structure
    type
    ;
  inherit (structure) field;
  authorities = type.enumeration [
    "account"
    "machine"
  ];
  bounds = {
    hour = 23;
    minute = 59;
  };
  pruning_errors =
    { value, path, ... }:
    let
      time_errors =
        name:
        let
          time_value = value.${name} or 0;
          upper_bound = bounds.${name};
          conformity = time_value >= 0 && time_value <= upper_bound;
          mismatch = error.mismatch.type {
            path = path ++ [ name ];
            expectation = "an integer from 0 to ${toString upper_bound}";
            finding = "the integer ${toString time_value}";
          };
        in
        if conformity then [ ] else [ mismatch ];
    in
    concatMap time_errors (attrNames bounds);
  pruning = structure.specification (structure "container pruning" {
    hour = field type.integer { default = 3; };
    minute = field type.integer { default = 0; };
  }) { errors = pruning_errors; };
  authority_pruning_errors =
    { value, path, ... }:
    let
      pruning = value.pruning or null;
      authority = value.authority or "account";
      pruning_error = error.mismatch.type {
        path = path ++ [ "pruning" ];
        expectation = "none for the engine of an account";
        finding = "a time of pruning, which no task of the machine realizes";
      };
    in
    if authority == "account" && pruning != null then [ pruning_error ] else [ ];
  engine = structure "container engine" {
    authority = field authorities { default = "account"; };
    pruning = field (type.option pruning) { default = null; };
  };
  pruning_task =
    {
      program,
      engine,
      pruning,
    }:
    {
      name = "container_pruning_${engine}";
      invocation = process.invocation program [
        "system"
        "prune"
        "--force"
      ];
      time = { inherit (pruning) hour minute; };
    };
in
port {
  adapter_cost = cost.activation;
  entry = "engine";
  presence = presence.option;
  markers = [ authority.machine_marker ];
  settings = structure.specification engine {
    errors = authority_pruning_errors;
  };
}
// {
  inherit pruning_task;
}

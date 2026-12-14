{ cymenixos, ... }:
let
  inherit (builtins) attrNames concatMap;
  inherit (cymenixos)
    authority
    cardinality
    cost
    error
    port
    structure
    type
    ;
  inherit (structure) field list_field option_field;
  inherit (cymenixos.process.structures) duration;
  authorities = type.enumeration [
    "account"
    "machine"
  ];
  image_selections = type.enumeration [
    "dangling"
    "all"
  ];
  bounds = {
    hour = 23;
    minute = 59;
  };
  time_errors =
    { value, path, ... }:
    let
      bound_errors =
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
    concatMap bound_errors (attrNames bounds);
  pruning = structure.specification (structure "container pruning" {
    hour = field type.integer { default = 3; };
    minute = field type.integer { default = 0; };
    images = field image_selections { default = "dangling"; };
    volume_removal = field type.boolean { default = false; };
    age = option_field duration;
  }) { errors = time_errors; };
  subnet = structure "container subnet" {
    address = field type.text { };
    gateway = field type.text { };
  };
  network = structure "container network" {
    subnets = list_field subnet;
  };
  authority_errors =
    { value, path, ... }:
    let
      pruning = value.pruning or null;
      subnets = value.network.subnets or [ ];
      account_authority = (value.authority or "account") == "account";
      pruning_error = error.mismatch.type {
        path = path ++ [ "pruning" ];
        expectation = "none for the engine of an account";
        finding = "a time of pruning, which no task of the machine realizes";
      };
      subnet_error = error.mismatch.type {
        path = path ++ [
          "network"
          "subnets"
        ];
        expectation = "none for the engine of an account";
        finding = "subnets, which no network of the machine realizes";
      };
      account_pruning_errors = if pruning == null then [ ] else [ pruning_error ];
      account_subnet_errors = if subnets == [ ] then [ ] else [ subnet_error ];
    in
    if account_authority then
      account_pruning_errors ++ account_subnet_errors
    else
      [ ];
  engine = structure "container engine" {
    authority = field authorities { default = "account"; };
    pruning = field (type.option pruning) { default = null; };
    network = field network { default = { }; };
  };
in
port {
  adapters = cardinality.multiple "engine";
  adapter_cost = cost.activation;
  markers = [ authority.machine_marker ];
  settings = structure.specification engine {
    errors = authority_errors;
  };
}

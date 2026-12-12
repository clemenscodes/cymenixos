{ cymenixos, ... }:
let
  inherit (builtins) attrNames concatMap;
  inherit (cymenixos)
    authority
    cardinality
    cost
    error
    packages
    port
    process
    structure
    type
    ;
  inherit (packages.lib) optional optionals;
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
  volume_states = type.enumeration [
    "retention"
    "removal"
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
  age_errors =
    { value, path, ... }:
    let
      age_presence = (value.age or null) != null;
      volume_removal = (value.volumes or "retention") == "removal";
      mismatch = error.mismatch.type {
        path = path ++ [ "age" ];
        expectation = "no age where the pruning removes volumes";
        finding = "an age, which no engine applies to volumes";
      };
    in
    if age_presence && volume_removal then [ mismatch ] else [ ];
  pruning_errors = arguments: time_errors arguments ++ age_errors arguments;
  pruning = structure.specification (structure "container pruning" {
    hour = field type.integer { default = 3; };
    minute = field type.integer { default = 0; };
    images = field image_selections { default = "dangling"; };
    volumes = field volume_states { default = "retention"; };
    age = option_field duration;
  }) { errors = pruning_errors; };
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
      account_pruning_errors = optional (pruning != null) pruning_error;
      account_subnet_errors = optional (subnets != [ ]) subnet_error;
    in
    optionals account_authority (account_pruning_errors ++ account_subnet_errors);
  engine = structure "container engine" {
    authority = field authorities { default = "account"; };
    pruning = field (type.option pruning) { default = null; };
    network = field network { default = { }; };
  };
  age_arguments =
    age:
    optionals (age != null) [
      "--filter"
      "until=${toString (age.milliseconds / 1000)}s"
    ];
  pruning_task =
    {
      program,
      engine,
      pruning,
    }:
    {
      name = "container_pruning_${engine}";
      invocation = process.invocation program (
        [
          "system"
          "prune"
          "--force"
        ]
        ++ optional (pruning.images == "all") "--all"
        ++ optional (pruning.volumes == "removal") "--volumes"
        ++ age_arguments pruning.age
      );
      time = { inherit (pruning) hour minute; };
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
// {
  inherit pruning_task;
}

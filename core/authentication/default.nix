{
  module_system,
  authority,
}: let
  inherit (module_system) cost port structure type;
  factor_port = port {
    name = "authentication.factor";
    adapter_cost = cost.activation;
    markers = [authority.machine_marker];
  };
  policy = structure.closed "authentication policy" {
    variant = structure.field (type.enumeration ["factor" "conjunction" "disjunction" "threshold"]) {};
    factor = structure.field (type.option (type.adapter factor_port)) {default = null;};
    policies = structure.field (type.list policy) {default = [];};
    count = structure.field type.integer {default = 0;};
  };
in {
  inherit factor_port policy;
  factor = selection: {
    variant = "factor";
    factor = selection;
  };
  conjunction = policies: {
    variant = "conjunction";
    inherit policies;
  };
  disjunction = policies: {
    variant = "disjunction";
    inherit policies;
  };
  threshold = count: policies: {
    variant = "threshold";
    inherit count policies;
  };
}

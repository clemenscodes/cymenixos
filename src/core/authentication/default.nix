{ module_system, error }:
let
  inherit (builtins)
    all
    elem
    filter
    length
    ;
  inherit (module_system) structure type;
  inherit (structure) field list_field;
  policy_errors =
    { value, path, ... }:
    let
      inherit (value) variant;
      factor = value.factor or null;
      policies = value.policies or [ ];
      count = value.count or 0;
      member_count = length policies;
      field_arguments = field_name: {
        path = path ++ [ field_name ];
        structure_name = "authentication policy";
        variant_name = variant;
      };
      absence_error =
        field_name: error.absence.variant_field (field_arguments field_name);
      excess_error =
        field_name: error.excess.variant_field (field_arguments field_name);
      factor_absence = if factor == null then [ (absence_error "factor") ] else [ ];
      factor_excess = if factor == null then [ ] else [ (excess_error "factor") ];
      policy_excess = if policies == [ ] then [ ] else [ (excess_error "policies") ];
      count_excess = if count == 0 then [ ] else [ (excess_error "count") ];
      member_count_error = error.mismatch.member_count {
        path = path ++ [ "policies" ];
        structure_name = "authentication policy";
        variant_name = variant;
        expectation = "at least two policies";
        count = member_count;
      };
      member_count_errors = if member_count >= 2 then [ ] else [ member_count_error ];
      threshold_error = error.mismatch.threshold {
        path = path ++ [ "count" ];
        inherit member_count count;
      };
      threshold_conformity = count >= 1 && count <= member_count;
      threshold_errors = if threshold_conformity then [ ] else [ threshold_error ];
    in
    if variant == "factor" then
      factor_absence ++ policy_excess ++ count_excess
    else if variant == "threshold" then
      factor_excess ++ threshold_errors
    else
      factor_excess ++ count_excess ++ member_count_errors;
  plain_policy = structure "authentication policy" {
    variant = field (type.enumeration [
      "factor"
      "conjunction"
      "disjunction"
      "threshold"
    ]) { };
    factor = field (type.option type.text) { default = null; };
    policies = list_field policy_structure;
    count = field type.integer { default = 0; };
  };
  policy_structure = structure.specification plain_policy {
    errors = policy_errors;
  };
  policy_presence = item: (item.type.name or null) == policy_structure.name;
  policy_items =
    root:
    let
      walked_items = type.items {
        type = policy_structure;
        value = root;
      };
    in
    filter policy_presence walked_items;
  factor_presence = member: member.variant == "factor";
  factor_item_presence = item: factor_presence item.value;
  factor_items = root: filter factor_item_presence (policy_items root);
  factor_name = member: member.factor;
in
{
  policy = policy_structure;
  factor = name: {
    variant = "factor";
    factor = name;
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
  factor_errors =
    {
      policy,
      names,
      path,
      key,
    }:
    let
      absence_presence = item: !(elem item.value.factor names);
      items = factor_items policy;
      absence_error =
        item:
        module_system.error.absence.entry {
          path = path ++ item.path ++ [ "factor" ];
          inherit key;
          entry_name = item.value.factor;
        };
    in
    map absence_error (filter absence_presence items);
  alternatives =
    root:
    let
      factor_disjunction_presence =
        root.variant == "disjunction" && all factor_presence root.policies;
    in
    if root.variant == "factor" then
      [ root.factor ]
    else if factor_disjunction_presence then
      map factor_name root.policies
    else
      null;
}

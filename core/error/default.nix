{module_system}: let
  inherit (module_system.error) path_text;
  owner_text = owner:
    if owner.variant == "machine"
    then "the machine"
    else "the account ${owner.account_name}";
  descriptions = {
    authority_mismatch = error: "the structure ${error.structure_name} receives the field ${error.field_name}, whose port ${error.port_name} belongs to ${error.finding} and not to ${error.expectation}";
    authority_absence = error: "the structure ${error.structure_name} receives the field ${error.field_name}, whose port ${error.port_name} names no authority";
    action_absence = error: "${path_text error.path}: the resource kind ${error.kind_name} has no action ${error.action_name}";
    acknowledgement_absence = error: "${path_text error.path}: the action ${error.action_name} of the resource kind ${error.kind_name} equals the authority of the machine, and the grant states no acknowledgement of it";
    ownership_mismatch = error: "${path_text error.path}: the resource ${error.resource_name} belongs to ${owner_text error.owner}, so the account ${error.account_name} grants nothing of it";
  };
  all_descriptions = module_system.error.descriptions // descriptions;
in {
  authority_mismatch = {
    structure_name,
    field_name,
    port_name,
    expectation,
    finding,
  }: {
    variant = "authority_mismatch";
    inherit structure_name field_name port_name expectation finding;
  };
  authority_absence = {
    structure_name,
    field_name,
    port_name,
  }: {
    variant = "authority_absence";
    inherit structure_name field_name port_name;
  };
  action_absence = {
    path,
    kind_name,
    action_name,
  }: {
    variant = "action_absence";
    inherit path kind_name action_name;
  };
  acknowledgement_absence = {
    path,
    kind_name,
    action_name,
  }: {
    variant = "acknowledgement_absence";
    inherit path kind_name action_name;
  };
  ownership_mismatch = {
    path,
    resource_name,
    owner,
    account_name,
  }: {
    variant = "ownership_mismatch";
    inherit path resource_name owner account_name;
  };
  descriptions = all_descriptions;
  description = error: all_descriptions.${error.variant} error;
  prefixed_error = prefix: error:
    error
    // (
      if builtins.hasAttr "path" error
      then {path = prefix ++ error.path;}
      else {}
    )
    // (
      if builtins.hasAttr "paths" error
      then {paths = map (path: prefix ++ path) error.paths;}
      else {}
    );
}

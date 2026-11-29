{
  module_system,
  authentication,
  error,
}: let
  inherit (module_system) structure type;
  machine_owner = {variant = "machine";};
  resource_kind_structure = structure.closed "resource kind" {
    name = structure.field type.text {};
    actions = structure.field (type.list type.text) {};
    escalations = structure.field (type.list type.text) {default = [];};
  };
  owner_structure = structure.closed "owner" {
    variant = structure.field (type.enumeration ["machine" "account"]) {};
    account_name = structure.field (type.option type.text) {default = null;};
  };
  resource_structure = structure.closed "resource" {
    name = structure.field type.text {};
    kind = structure.field resource_kind_structure {};
    owner = structure.field owner_structure {default = machine_owner;};
  };
  condition_structure = structure.closed "condition" {
    variant = structure.field (type.enumeration ["presence" "origin_seat" "origin_network" "authentication" "conjunction" "disjunction" "negation"]) {};
    conditions = structure.field (type.list condition_structure) {default = [];};
    policy = structure.field (type.option authentication.policy) {default = null;};
  };
  grant_structure = structure.closed "grant" {
    resource = structure.field resource_structure {};
    actions = structure.field (type.list type.text) {};
    condition = structure.field (type.option condition_structure) {default = null;};
    acknowledgement = structure.field (type.option (type.enumeration ["machine_authority"])) {default = null;};
  };
  role_structure = structure.closed "role" {
    name = structure.field type.text {};
    grants = structure.field (type.list grant_structure) {default = [];};
  };
  account_authorization_structure = structure.closed "account authorization" {
    roles = structure.field (type.list role_structure) {default = [];};
    grants = structure.field (type.list grant_structure) {default = [];};
  };
  authorization_structure = structure.closed "authorization" {
    accounts = structure.field (type.map account_authorization_structure) {default = {};};
  };
  indexed_entries = entries:
    builtins.genList (index: {
      inherit index;
      entry = builtins.elemAt entries index;
    }) (builtins.length entries);
  placed_grants = authorization_value:
    builtins.concatMap (account_name: let
      account_value = authorization_value.accounts.${account_name};
      account_path = ["accounts" account_name];
    in
      map (placement: {
        inherit account_name;
        role_name = null;
        grant = placement.entry;
        path = account_path ++ ["grants" placement.index];
      }) (indexed_entries (account_value.grants or []))
      ++ builtins.concatMap (role_placement:
        map (placement: {
          inherit account_name;
          role_name = role_placement.entry.name;
          grant = placement.entry;
          path = account_path ++ ["roles" role_placement.index "grants" placement.index];
        }) (indexed_entries (role_placement.entry.grants or [])))
      (indexed_entries (account_value.roles or [])))
    (builtins.attrNames (authorization_value.accounts or {}));
  grant_errors = granting_account_name: placed_grant: let
    granted_resource = placed_grant.grant.resource;
    resource_owner = granted_resource.owner or machine_owner;
    acknowledgement = placed_grant.grant.acknowledgement or null;
    action_errors = builtins.concatMap (placement:
      if builtins.elem placement.entry granted_resource.kind.actions
      then
        if builtins.elem placement.entry (granted_resource.kind.escalations or []) && acknowledgement == null
        then [
          (error.acknowledgement_absence {
            path = placed_grant.path ++ ["actions" placement.index];
            kind_name = granted_resource.kind.name;
            action_name = placement.entry;
          })
        ]
        else []
      else [
        (error.action_absence {
          path = placed_grant.path ++ ["actions" placement.index];
          kind_name = granted_resource.kind.name;
          action_name = placement.entry;
        })
      ]) (indexed_entries placed_grant.grant.actions);
    ownership_errors =
      if granting_account_name == null || (resource_owner.variant == "account" && resource_owner.account_name == granting_account_name)
      then []
      else [
        (error.ownership_mismatch {
          path = placed_grant.path ++ ["resource"];
          resource_name = granted_resource.name;
          owner = resource_owner;
          account_name = granting_account_name;
        })
      ];
  in
    action_errors ++ ownership_errors;
in {
  inherit resource_kind_structure owner_structure resource_structure condition_structure grant_structure role_structure account_authorization_structure authorization_structure machine_owner;
  account_owner = account_name: {
    variant = "account";
    inherit account_name;
  };
  resource_kind = {
    name,
    actions,
    escalations ? [],
  }: {inherit name actions escalations;};
  resource = {
    name,
    kind,
    owner ? machine_owner,
  }: {inherit name kind owner;};
  condition = {
    presence = {variant = "presence";};
    origin_seat = {variant = "origin_seat";};
    origin_network = {variant = "origin_network";};
    authentication = policy: {
      variant = "authentication";
      inherit policy;
    };
    conjunction = conditions: {
      variant = "conjunction";
      inherit conditions;
    };
    disjunction = conditions: {
      variant = "disjunction";
      inherit conditions;
    };
    negation = negated_condition: {
      variant = "negation";
      conditions = [negated_condition];
    };
  };
  grant = granted_resource: actions: declaration: {resource = granted_resource;} // {inherit actions;} // declaration;
  role = name: grants: {inherit name grants;};
  acknowledgement.machine_authority = "machine_authority";
  errors = {
    authorization,
    path ? [],
    account_name ? null,
  }:
    map (error.prefixed_error path) (builtins.concatMap (grant_errors account_name) (placed_grants authorization));
  effective_grants = {
    authorization,
    account_name,
  }:
    map (placed_grant: {
      resource_name = placed_grant.grant.resource.name;
      inherit (placed_grant.grant) actions;
      inherit (placed_grant) role_name;
    }) (builtins.filter (placed_grant: placed_grant.account_name == account_name) (placed_grants authorization));
}

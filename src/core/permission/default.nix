{
  module_system,
  authentication,
  error,
}:
let
  inherit (builtins)
    add
    all
    attrNames
    concatMap
    concatStringsSep
    elem
    elemAt
    filter
    foldl'
    genList
    head
    length
    lessThan
    listToAttrs
    sort
    toJSON
    ;
  inherit (module_system) structure table type;
  inherit (structure) field list_field;
  inherit (table) identity named_values;
  machine_owner = {
    variant = "machine";
  };
  account_owner = account_name: {
    variant = "account";
    inherit account_name;
  };
  same_owner_presence =
    left: right:
    left.variant == right.variant
    && (left.account_name or null) == (right.account_name or null);
  leaf_variants = [
    "presence"
    "origin_seat"
    "origin_network"
  ];
  grouping_variants = [
    "conjunction"
    "disjunction"
  ];
  composite_variants = grouping_variants ++ [ "negation" ];
  condition_variants =
    leaf_variants ++ [ "authentication" ] ++ composite_variants;
  resource_kind_structure = structure "resource kind" {
    name = field type.text { };
    actions = field (type.list type.text) { };
    escalations = list_field type.text;
  };
  owner_errors =
    { value, path, ... }:
    let
      inherit (value) variant;
      account_name = value.account_name or null;
      field_arguments = {
        path = path ++ [ "account_name" ];
        structure_name = "owner";
        variant_name = variant;
      };
      absence_presence = variant == "account" && account_name == null;
      excess_presence = variant == "machine" && account_name != null;
    in
    if absence_presence then
      [ (error.absence.variant_field field_arguments) ]
    else if excess_presence then
      [ (error.excess.variant_field field_arguments) ]
    else
      [ ];
  plain_owner_structure = structure "owner" {
    variant = field (type.enumeration [
      "machine"
      "account"
    ]) { };
    account_name = field (type.option type.text) { default = null; };
  };
  owner_structure = structure.specification plain_owner_structure {
    errors = owner_errors;
  };
  resource_structure = structure "resource" {
    name = field type.text { };
    kind = field resource_kind_structure { };
    owner = field owner_structure { default = machine_owner; };
    path = field (type.option type.text) { default = null; };
  };
  condition_errors =
    { value, path, ... }:
    let
      inherit (value) variant;
      conditions = value.conditions or [ ];
      policy = value.policy or null;
      count = length conditions;
      field_arguments = field_name: {
        path = path ++ [ field_name ];
        structure_name = "condition";
        variant_name = variant;
      };
      excess_error =
        field_name: error.excess.variant_field (field_arguments field_name);
      condition_excess =
        if conditions == [ ] then [ ] else [ (excess_error "conditions") ];
      policy_excess = if policy == null then [ ] else [ (excess_error "policy") ];
      policy_absence_error = error.absence.variant_field (field_arguments "policy");
      policy_absence = if policy == null then [ policy_absence_error ] else [ ];
      count_error =
        expectation:
        error.mismatch.member_count {
          path = path ++ [ "conditions" ];
          structure_name = "condition";
          variant_name = variant;
          inherit expectation count;
        };
      negation_errors =
        if count == 1 then [ ] else [ (count_error "exactly one condition") ];
      grouping_errors =
        if count >= 2 then [ ] else [ (count_error "at least two conditions") ];
    in
    if elem variant leaf_variants then
      condition_excess ++ policy_excess
    else if variant == "authentication" then
      policy_absence ++ condition_excess
    else if variant == "negation" then
      policy_excess ++ negation_errors
    else
      policy_excess ++ grouping_errors;
  plain_condition_structure = structure "condition" {
    variant = field (type.enumeration condition_variants) { };
    conditions = list_field condition_structure;
    policy = field (type.option authentication.policy) {
      default = null;
    };
  };
  condition_structure = structure.specification plain_condition_structure {
    errors = condition_errors;
  };
  acknowledgement_type = type.option (type.enumeration [ "machine_authority" ]);
  grant_structure = structure "grant" {
    resource = field resource_structure { };
    actions = field (type.list type.text) { };
    condition = field (type.option condition_structure) {
      default = null;
    };
    acknowledgement = field acknowledgement_type { default = null; };
  };
  role_structure = structure "role" {
    name = field type.text { };
    grants = list_field grant_structure;
  };
  account_authorization_structure = structure "account authorization" {
    roles = list_field role_structure;
    grants = list_field grant_structure;
  };
  service_account_structure = structure "service account authorization" {
    acknowledgement = field acknowledgement_type { default = null; };
  };
  plain_authorization_structure = structure "authorization" {
    accounts = field (type.map account_authorization_structure) {
      default = { };
    };
    service_accounts = field (type.map service_account_structure) {
      default = { };
    };
  };
  authorization_specification_errors =
    { value, path, ... }:
    authorization_errors {
      authorization = value;
      inherit path;
    };
  authorization_structure =
    structure.specification plain_authorization_structure
      {
        errors = authorization_specification_errors;
      };
  principal_structure = structure "principal" {
    variant = field (type.enumeration [
      "account"
      "service_account"
    ]) { };
    name = field type.text { };
  };
  plain_need_structure = structure "need" {
    principal = field principal_structure { };
    role_key = field (type.option type.text) { default = null; };
    resource = field resource_structure { };
    actions = field (type.list type.text) { };
    mechanisms = list_field type.text;
  };
  need_specification_errors =
    { value, path, ... }:
    let
      inherit (value.principal) variant;
      role_key = value.role_key or null;
      mechanisms = value.mechanisms or [ ];
      field_arguments = field_name: {
        path = path ++ [ field_name ];
        structure_name = "need";
        variant_name = variant;
      };
      role_absence = error.absence.variant_field (field_arguments "role_key");
      role_excess = error.excess.variant_field (field_arguments "role_key");
      mechanism_excess = error.excess.variant_field (field_arguments "mechanisms");
      role_absence_errors = if role_key == null then [ role_absence ] else [ ];
      mechanism_errors = if mechanisms == [ ] then [ ] else [ mechanism_excess ];
      account_errors = role_absence_errors ++ mechanism_errors;
      identity_errors = if role_key == null then [ ] else [ role_excess ];
    in
    if variant == "account" then account_errors else identity_errors;
  need_structure = structure.specification plain_need_structure {
    errors = need_specification_errors;
  };
  realization_structure = structure "realization" {
    resource_name = field type.text { };
    actions = field (type.list type.text) { };
  };
  work_structure = structure "authorization work" {
    providers = list_field type.derivation;
    needs = list_field need_structure;
    realizations = list_field realization_structure;
  };
  mechanism_structure = structure "mechanism" {
    name = field type.text { };
    predicates = list_field (type.enumeration condition_variants);
    requirements = list_field (type.enumeration condition_variants);
  };
  grant_record_structure = structure "grant record" {
    principal = field principal_structure { };
    resource_name = field type.text { };
    kind_name = field type.text { };
    actions = field (type.list type.text) { };
    condition_description = field (type.option type.text) {
      default = null;
    };
    role_name = field (type.option type.text) { default = null; };
    mechanisms = field (type.list type.text) { };
  };
  resource_kind =
    {
      name,
      actions,
      escalations ? [ ],
    }:
    {
      inherit name actions escalations;
    };
  resource_value =
    {
      name,
      kind,
      owner ? machine_owner,
    }:
    {
      inherit name kind owner;
    };
  use_kind =
    name:
    resource_kind {
      inherit name;
      actions = [ "use" ];
    };
  device_use_kind_names = [
    "audio"
    "camera"
    "game_controller"
    "smart_card"
    "serial_port"
    "hardware_virtualization"
    "trusted_platform_module"
    "keyboard_configuration"
    "pointer_configuration"
    "bus_bridge"
  ];
  service_use_kind_names = [
    "lighting_controller"
    "realtime_scheduling"
  ];
  use_kind_names = device_use_kind_names ++ service_use_kind_names;
  device_kind_names = [ "graphics" ] ++ device_use_kind_names;
  use_kinds = table identity use_kind use_kind_names;
  resource_kinds = use_kinds // {
    graphics = resource_kind {
      name = "graphics";
      actions = [
        "use"
        "capture"
      ];
      escalations = [ "capture" ];
    };
    input_device_creation = resource_kind {
      name = "input_device_creation";
      actions = [ "create" ];
      escalations = [ "create" ];
    };
    inter_integrated_circuit_bus = resource_kind {
      name = "inter_integrated_circuit_bus";
      actions = [ "use" ];
      escalations = [ "use" ];
    };
    network = resource_kind {
      name = "network";
      actions = [ "listen" ];
    };
    removable_storage = resource_kind {
      name = "removable_storage";
      actions = [
        "mount"
        "unmount"
        "format"
      ];
    };
    network_connections = resource_kind {
      name = "network_connections";
      actions = [
        "observe"
        "connect"
        "configure"
      ];
    };
    power = resource_kind {
      name = "power";
      actions = [
        "suspend"
        "hibernate"
        "reboot"
        "power_off"
      ];
    };
    time = resource_kind {
      name = "time";
      actions = [
        "observe"
        "set"
      ];
    };
    service_endpoint = resource_kind {
      name = "service_endpoint";
      actions = [
        "use"
        "administer"
      ];
      escalations = [ "administer" ];
    };
    file_tree = resource_kind {
      name = "file_tree";
      actions = [
        "read"
        "write"
        "execute"
      ];
    };
    input_devices = resource_kind {
      name = "input_devices";
      actions = [ "read" ];
      escalations = [ "read" ];
    };
    machine_authority = resource_kind {
      name = "machine_authority";
      actions = [ "act" ];
      escalations = [ "act" ];
    };
  };
  kind_names = device_kind_names ++ [
    "input_device_creation"
    "lighting_controller"
    "realtime_scheduling"
    "inter_integrated_circuit_bus"
    "network"
    "removable_storage"
    "network_connections"
    "power"
    "time"
    "machine_authority"
    "input_devices"
  ];
  endpoint_names = [
    "hypervisor"
    "container_engine"
    "bluetooth"
    "package_store"
    "seat"
  ];
  kind_resource =
    name:
    resource_value {
      inherit name;
      kind = resource_kinds.${name};
    };
  endpoint_resource =
    name:
    resource_value {
      inherit name;
      kind = resource_kinds.service_endpoint;
    };
  kind_resources = table identity kind_resource kind_names;
  endpoint_resources = table identity endpoint_resource endpoint_names;
  resources = kind_resources // endpoint_resources;
  file_tree_resource =
    {
      name,
      path,
      owner,
    }:
    resource_value {
      inherit name owner;
      kind = resource_kinds.file_tree;
    }
    // {
      inherit path;
    };
  account_principal = name: {
    variant = "account";
    inherit name;
  };
  service_principal = name: {
    variant = "service_account";
    inherit name;
  };
  indexed_entries =
    entries:
    let
      indexed_entry = index: {
        inherit index;
        entry = elemAt entries index;
      };
    in
    genList indexed_entry (length entries);
  account_grants =
    authorization_value: account_name:
    let
      account_value = authorization_value.accounts.${account_name};
      principal = account_principal account_name;
      account_path = [
        "accounts"
        account_name
      ];
      own_grant = position: {
        inherit account_name principal;
        role_name = null;
        grant = position.entry;
        path = account_path ++ [
          "grants"
          position.index
        ];
      };
      role_grants =
        role_position:
        let
          role_grant = position: {
            inherit account_name principal;
            role_name = role_position.entry.name;
            grant = position.entry;
            path = account_path ++ [
              "roles"
              role_position.index
              "grants"
              position.index
            ];
          };
          grant_entries = indexed_entries (role_position.entry.grants or [ ]);
        in
        map role_grant grant_entries;
      own_entries = indexed_entries (account_value.grants or [ ]);
      role_entries = indexed_entries (account_value.roles or [ ]);
    in
    map own_grant own_entries ++ concatMap role_grants role_entries;
  located_grants =
    authorization_value:
    let
      account_names = attrNames (authorization_value.accounts or { });
    in
    concatMap (account_grants authorization_value) account_names;
  identity_acknowledgement =
    authorization_value: identity:
    let
      identities = authorization_value.service_accounts or { };
      identity_value = identities.${identity} or { };
    in
    identity_value.acknowledgement or null;
  identity_need_presence = need: need.principal.variant == "service_account";
  account_need_presence = need: need.principal.variant == "account";
  located_need =
    authorization_value: need:
    let
      identity = need.principal.name;
    in
    {
      account_name = null;
      inherit (need) principal;
      role_name = null;
      mechanisms = need.mechanisms or [ ];
      grant = {
        inherit (need) resource actions;
        condition = null;
        acknowledgement = identity_acknowledgement authorization_value identity;
      };
      path = [
        "service_accounts"
        identity
      ];
    };
  action_error =
    constructor: located_grant: position:
    constructor {
      path = located_grant.path ++ [
        "actions"
        position.index
      ];
      kind_name = located_grant.grant.resource.kind.name;
      action_name = position.entry;
    };
  grant_acknowledgement_error = action_error error.absence.acknowledgement;
  need_acknowledgement_error =
    located_grant: position:
    error.absence.acknowledgement {
      path = located_grant.path ++ [ "acknowledgement" ];
      kind_name = located_grant.grant.resource.kind.name;
      action_name = position.entry;
    };
  action_errors =
    acknowledgement_error: located_grant:
    let
      granted_resource = located_grant.grant.resource;
      acknowledgement = located_grant.grant.acknowledgement or null;
      inherit (granted_resource.kind) actions;
      escalations = granted_resource.kind.escalations or [ ];
      location_errors =
        position:
        let
          action_name = position.entry;
          escalation_presence = elem action_name escalations;
        in
        if !(elem action_name actions) then
          [ (action_error error.absence.action located_grant position) ]
        else if escalation_presence && acknowledgement == null then
          [ (acknowledgement_error located_grant position) ]
        else
          [ ];
      action_entries = indexed_entries located_grant.grant.actions;
    in
    concatMap location_errors action_entries;
  ownership_errors =
    grantor: located_grant:
    let
      granted_resource = located_grant.grant.resource;
      resource_owner = granted_resource.owner or machine_owner;
      ownership_error = error.mismatch.ownership {
        path = located_grant.path ++ [ "resource" ];
        resource_name = granted_resource.name;
        owner = resource_owner;
        inherit grantor;
      };
      ownership_presence = same_owner_presence resource_owner grantor;
    in
    if ownership_presence then [ ] else [ ownership_error ];
  grant_errors =
    grantor: located_grant:
    action_errors grant_acknowledgement_error located_grant
    ++ ownership_errors grantor located_grant;
  authorization_errors =
    {
      authorization,
      path ? [ ],
      grantor ? machine_owner,
    }:
    let
      granted_positions = located_grants authorization;
      errors = concatMap (grant_errors grantor) granted_positions;
    in
    map (module_system.error.prefixed_error path) errors;
  identity_need_errors =
    {
      authorization,
      needs,
      grantor,
    }:
    let
      identity_needs = filter identity_need_presence needs;
      located_needs = map (located_need authorization) identity_needs;
      located_need_errors =
        located_need_value:
        action_errors need_acknowledgement_error located_need_value
        ++ ownership_errors grantor located_need_value;
    in
    concatMap located_need_errors located_needs;
  account_need_errors =
    {
      grants,
      needs,
    }:
    let
      account_needs = filter account_need_presence needs;
      grant_actions = grant: grant.actions;
      need_action_errors =
        need:
        let
          inherit (need) principal role_key;
          resource_name = need.resource.name;
          kind_name = need.resource.kind.name;
          inherit (need.resource.kind) actions;
          path = [
            "accounts"
            principal.name
            "grants"
          ];
          covering_grant_presence =
            grant: grant.principal == principal && grant.resource_name == resource_name;
          covering_grants = filter covering_grant_presence grants;
          granted_actions = concatMap grant_actions covering_grants;
          stated_action_errors =
            action:
            if !(elem action actions) then
              [
                (error.absence.action {
                  inherit path kind_name;
                  action_name = action;
                })
              ]
            else if elem action granted_actions then
              [ ]
            else
              [
                (error.absence.grant {
                  inherit path role_key resource_name;
                  account_name = principal.name;
                  action_name = action;
                })
              ];
        in
        concatMap stated_action_errors need.actions;
    in
    concatMap need_action_errors account_needs;
  need_errors =
    {
      authorization,
      needs,
      grantor ? machine_owner,
    }:
    let
      grants = effective_grants { inherit authorization; };
      identity_errors = identity_need_errors {
        inherit authorization needs grantor;
      };
      account_errors = account_need_errors { inherit grants needs; };
    in
    identity_errors ++ account_errors;
  condition_item_presence =
    item: (item.type.name or null) == condition_structure.name;
  condition_items =
    {
      condition,
      path,
    }:
    let
      walked_items = type.items {
        type = condition_structure;
        value = condition;
        inherit path;
      };
    in
    filter condition_item_presence walked_items;
  located_condition_items =
    located_grant:
    condition_items {
      inherit (located_grant.grant) condition;
      path = located_grant.path ++ [ "condition" ];
    };
  condition_presence =
    located_grant: (located_grant.grant.condition or null) != null;
  authentication_presence =
    item:
    let
      authentication_condition_presence = item.value.variant == "authentication";
      policy_presence = (item.value.policy or null) != null;
    in
    authentication_condition_presence && policy_presence;
  factor_errors =
    {
      authorization,
      names,
      key,
    }:
    let
      positions = located_grants authorization;
      conditioned_grants = filter condition_presence positions;
      walked_items = concatMap located_condition_items conditioned_grants;
      authentication_items = filter authentication_presence walked_items;
      policy_errors =
        item:
        authentication.factor_errors {
          inherit (item.value) policy;
          inherit names key;
          path = item.path ++ [ "policy" ];
        };
    in
    concatMap policy_errors authentication_items;
  effective_grant = located_grant: {
    inherit (located_grant) principal role_name path;
    resource_name = located_grant.grant.resource.name;
    kind_name = located_grant.grant.resource.kind.name;
    inherit (located_grant.grant) actions;
    condition = located_grant.grant.condition or null;
    mechanisms = located_grant.mechanisms or [ ];
    resource_path = located_grant.grant.resource.path or null;
    resource_owner = located_grant.grant.resource.owner or machine_owner;
  };
  effective_grants =
    {
      authorization,
      needs ? [ ],
    }:
    let
      account_positions = located_grants authorization;
      identity_needs = filter identity_need_presence needs;
      need_positions = map (located_need authorization) identity_needs;
    in
    map effective_grant (account_positions ++ need_positions);
  mechanism_value =
    {
      name,
      predicates ? [ ],
      requirements ? [ ],
    }:
    {
      inherit name predicates requirements;
    };
  item_variant = item: {
    name = toJSON item.path;
    value = item.value.variant;
  };
  leaf_presence = item: !(elem item.value.variant composite_variants);
  enforcement_errors =
    {
      mechanism,
      condition,
      path,
    }:
    let
      condition_absence = condition == null;
      items =
        if condition_absence then [ ] else condition_items { inherit condition path; };
      variants = listToAttrs (map item_variant items);
      root_length = length path;
      requirement_position_presence =
        item:
        let
          ancestor_count = (length item.path - root_length) / 2;
          ancestor_path =
            ancestor_index: genList (elemAt item.path) (root_length + 2 * ancestor_index);
          ancestor_variant =
            ancestor_index: variants.${toJSON (ancestor_path ancestor_index)};
          ancestor_variants = genList ancestor_variant ancestor_count;
          conjunction_presence = variant: variant == "conjunction";
        in
        all conjunction_presence ancestor_variants;
      enforcement_presence =
        item:
        let
          inherit (item.value) variant;
          predicate_presence = elem variant mechanism.predicates;
          requirement_presence = elem variant mechanism.requirements;
        in
        predicate_presence
        || (requirement_presence && requirement_position_presence item);
      enforcement_absence = item: !(enforcement_presence item);
      leaf_items = filter leaf_presence items;
      absent_items = filter enforcement_absence leaf_items;
      absence_error =
        item:
        error.absence.enforcement {
          inherit (item) path;
          condition_variant = item.value.variant;
          mechanism_name = mechanism.name;
        };
    in
    map absence_error absent_items;
  leaf_value = _: _: null;
  list_value = _: child_values: child_values;
  option_value =
    _: child_values: if child_values == [ ] then null else elemAt child_values 0;
  structure_compositions = structure_value: {
    text = leaf_value;
    integer = leaf_value;
    boolean = leaf_value;
    derivation = leaf_value;
    enumeration = leaf_value;
    entry = leaf_value;
    adapter = leaf_value;
    collection = leaf_value;
    list = list_value;
    map = leaf_value;
    option = option_value;
    structure = structure_value;
  };
  condition_composition =
    composers: condition:
    let
      condition_member_text =
        item: index: text:
        let
          member = elemAt item.value.conditions index;
          grouping_presence = elem member.variant grouping_variants;
        in
        if grouping_presence then "(${text})" else text;
      policy_member_text =
        item: index: text:
        let
          member = elemAt item.value.policies index;
        in
        if member.variant == "factor" then text else "(${text})";
      member_texts =
        member_text: item: texts:
        let
          indexed_text = index: member_text item index (elemAt texts index);
        in
        genList indexed_text (length texts);
      condition_value =
        item: children:
        let
          inherit (item.value) variant;
          condition_texts = children.conditions or [ ];
          members = member_texts condition_member_text item condition_texts;
        in
        if variant == "authentication" then
          composers.authentication children.policy
        else if elem variant composite_variants then
          composers.${variant} members
        else
          composers.${variant};
      policy_value =
        item: children:
        let
          inherit (item.value) variant count;
          policy_texts = children.policies or [ ];
          members = member_texts policy_member_text item policy_texts;
        in
        if variant == "factor" then
          item.value.factor
        else if variant == "conjunction" then
          concatStringsSep " and " members
        else if variant == "disjunction" then
          concatStringsSep " or " members
        else
          "${toString count} of ${concatStringsSep ", " members}";
      structure_value =
        item: child_values:
        let
          children = named_values (type.child_names item) child_values;
          structure_name = item.type.name;
        in
        if structure_name == condition_structure.name then
          condition_value item children
        else if structure_name == authentication.policy.name then
          policy_value item children
        else
          null;
    in
    type.composition (structure_compositions structure_value) {
      type = condition_structure;
      value = condition;
    };
  description_composers = {
    presence = "in an active local session";
    origin_seat = "from a seat of the machine";
    origin_network = "over the network";
    authentication = policy_text: "after an authentication through ${policy_text}";
    conjunction = concatStringsSep " and ";
    disjunction = concatStringsSep " or ";
    negation = members: "not ${elemAt members 0}";
  };
  condition_description = condition_composition description_composers;
  item_variant_name = item: item.value.variant;
  condition_variant_names =
    condition:
    let
      items = condition_items {
        inherit condition;
        path = [ ];
      };
    in
    if condition == null then [ ] else map item_variant_name items;
  present_counts = filter (count: count != null);
  count_sum =
    counts:
    let
      present = present_counts counts;
    in
    if present == [ ] then null else foldl' add 0 present;
  count_minimum =
    counts:
    let
      present = present_counts counts;
    in
    if present == [ ] then null else head (sort lessThan present);
  threshold_count =
    count: counts:
    let
      ascending_counts = sort lessThan counts;
    in
    foldl' add 0 (genList (elemAt ascending_counts) count);
  factor_count =
    condition:
    let
      condition_count =
        item: children:
        let
          inherit (item.value) variant;
          member_counts = children.conditions or [ ];
        in
        if variant == "authentication" then
          children.policy
        else if variant == "conjunction" then
          count_sum member_counts
        else if variant == "disjunction" then
          count_minimum member_counts
        else
          null;
      policy_count =
        item: children:
        let
          inherit (item.value) variant;
          member_counts = children.policies or [ ];
        in
        if variant == "factor" then
          1
        else if variant == "conjunction" then
          count_sum member_counts
        else if variant == "disjunction" then
          count_minimum member_counts
        else
          threshold_count item.value.count member_counts;
      structure_value =
        item: child_values:
        let
          children = named_values (type.child_names item) child_values;
          structure_name = item.type.name;
        in
        if structure_name == condition_structure.name then
          condition_count item children
        else if structure_name == authentication.policy.name then
          policy_count item children
        else
          null;
    in
    type.composition (structure_compositions structure_value) {
      type = condition_structure;
      value = condition;
    };
  factor_combination =
    condition:
    let
      count = if condition == null then null else factor_count condition;
      conjunction_presence = count != null && count >= 2;
    in
    if conjunction_presence then "conjunction" else "alternative";
  grant_value =
    granted_resource: actions: declaration:
    {
      resource = granted_resource;
      inherit actions;
    }
    // declaration;
  need_value =
    {
      principal,
      resource,
      actions,
      role_key ? null,
      mechanisms ? [ ],
    }:
    {
      inherit
        principal
        role_key
        resource
        actions
        mechanisms
        ;
    };
in
{
  structures = {
    authorization = authorization_structure;
    work = work_structure;
    grant_record = grant_record_structure;
    mechanism = mechanism_structure;
    resource = resource_structure;
    realization = realization_structure;
    need = need_structure;
    condition = condition_structure;
    owner = owner_structure;
  };
  inherit resources factor_errors;
  resource = {
    __functor = _: resource_value;
    kind = {
      __functor = _: resource_kind;
      device_names = device_kind_names;
    };
    kinds = resource_kinds;
    file_tree = file_tree_resource;
  };
  owner = {
    machine = machine_owner;
    account = account_owner;
  };
  principal = {
    account = account_principal;
    service_account = service_principal;
  };
  condition = {
    presence = {
      variant = "presence";
    };
    origin_seat = {
      variant = "origin_seat";
    };
    origin_network = {
      variant = "origin_network";
    };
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
      conditions = [ negated_condition ];
    };
    description = condition_description;
    composition = condition_composition;
    variant_names = condition_variant_names;
    inherit factor_combination;
  };
  grant = {
    __functor = _: grant_value;
    effective_records = effective_grants;
  };
  role = name: grants: { inherit name grants; };
  need = {
    __functor = _: need_value;
    errors = need_errors;
  };
  mechanism = {
    __functor = _: mechanism_value;
    inherit enforcement_errors;
  };
  acknowledgement.machine_authority = "machine_authority";
  errors = authorization_errors;
}

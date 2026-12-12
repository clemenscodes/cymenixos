{ cymenixos, ... }:
let
  inherit (builtins)
    any
    attrNames
    catAttrs
    concatLists
    concatMap
    elem
    filter
    zipAttrsWith
    ;
  inherit (cymenixos.packages)
    acl
    coreutils
    findutils
    lib
    polkit
    util-linux
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatMapStrings
    optional
    optionals
    unique
    ;
  inherit (cymenixos)
    adapter
    contribution
    error
    permission
    ports
    process
    structure
    type
    ;
  rules = import ./rules { inherit cymenixos lib; };
  action_table = import ./actions { inherit lib; };
  tree_script = import ./trees { inherit lib; };
  tree_mechanism = permission.mechanism { name = "file_access_control_list"; };
  tree_permissions = {
    read = "rX";
    write = "w";
    execute = "x";
  };
  tree_permission = action: tree_permissions.${action};
  inherit (action_table) governed_identities;
  factor_key = ports.flavors.security.authentication.factors.key;
  session_predicates = [
    "presence"
    "origin_seat"
    "origin_network"
  ];
  realization_group = realization: realization.group;
  realization_messages = realization: realization.messages;
  group_realization = realization: realization.group != null;
  message_realization = realization: realization.messages != [ ];
  elevation_realization = realization: realization.elevation != null;
  identity_realization = realization: realization.action_identities != [ ];
  realization_identities = realization: realization.action_identities;
  authority_presence = record: record.kind_name == "machine_authority";
  group_mechanism = permission.mechanism { name = "group"; };
  bus_mechanism = permission.mechanism { name = "bus_policy"; };
  grant_record =
    entry:
    let
      inherit (entry) record;
      condition_presence = record.condition != null;
      description = permission.condition.description record.condition;
    in
    {
      inherit (record)
        principal
        resource_name
        kind_name
        actions
        role_name
        ;
      inherit (entry) mechanisms;
      condition_description = if condition_presence then description else null;
    };
  concatenation = _: concatLists;
  blank_translation = {
    mechanisms = [ ];
    errors = [ ];
    rules = [ ];
    accesses = [ ];
    memberships = [ ];
    combinations = [ ];
    trees = [ ];
    bus_accesses = [ ];
  };
  daemon_invocation = process.invocation "${polkit.out}/lib/polkit-1/polkitd" [
    "--no-debug"
  ];
  daemon_readiness = cymenixos.linux.bus_name_readiness "org.freedesktop.PolicyKit1";
  confirmation_settings = structure "polkit confirmation" {
    retention = structure.field (type.enumeration [
      "omission"
      "retention"
    ]) { default = "omission"; };
  };
in
adapter {
  port = ports.flavors.security.authorization;
  name = "polkit";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.services.message_bus
    ports.flavors.security.authentication.stack
    ports.flavors.hardware.devices
    ports.flavors.base.hierarchy
  ];
  settings = structure "polkit" {
    confirmation = structure.field confirmation_settings { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      contributions,
      ...
    }:
    let
      inherit (dependencies) factors login;
      factor_names = optionals (factors != null) (attrNames factors.entries);
      providers = contribution.values [ "providers" ] contributions;
      needs = contribution.values [ "needs" ] contributions;
      realizations = contribution.values [ "realizations" ] contributions;
      session_presence = login != null && login.presence != null;
      session_marker =
        if session_presence then login.presence.device_marker else null;
      polkit_mechanism = permission.mechanism {
        name = "polkit";
        predicates = optionals session_presence session_predicates;
        requirements = [ "authentication" ];
      };
      session_mechanism = permission.mechanism {
        name = "session_access_control_list";
        requirements = optionals session_presence [ "presence" ];
      };
      effective_grants = permission.grant.effective_records {
        authorization = node;
        inherit needs;
      };
      condition_errors =
        mechanism: record:
        permission.mechanism.enforcement_errors {
          inherit mechanism;
          inherit (record) condition;
          path = record.path ++ [ "condition" ];
        };
      rule_translation =
        record: identity_list:
        let
          rule_presence = authority_presence record || identity_list != [ ];
          mechanism_name = if rule_presence then "polkit_rule" else "open_service";
          rule_errors = condition_errors polkit_mechanism record;
          grant_rule = {
            principal_name = record.principal.name;
            identities = if authority_presence record then null else identity_list;
            inherit (record) condition;
          };
        in
        {
          mechanisms = [ mechanism_name ];
          errors = optionals rule_presence rule_errors;
          rules = optional rule_presence grant_rule;
          combinations = optional rule_presence (
            permission.condition.factor_combination record.condition
          );
        };
      table_translation =
        record: identities:
        let
          action_identities = action: identities.${action};
        in
        rule_translation record (concatMap action_identities record.actions);
      identity_translation =
        record: identity_realizations:
        let
          identity_list = concatMap realization_identities identity_realizations;
        in
        rule_translation record (unique identity_list);
      elevation_translation =
        record: elevation:
        let
          inherit (elevation) mechanism groups;
          variant_names = permission.condition.variant_names record.condition;
          confirmation = elem "authentication" variant_names;
          combination = permission.condition.factor_combination record.condition;
          conjunction = combination == "conjunction";
          confirmation_group =
            if conjunction then groups.conjunction else groups.confirmation;
          group = if confirmation then confirmation_group else groups.passage;
          membership = {
            inherit group;
            account = record.principal.name;
          };
        in
        {
          mechanisms = [ mechanism.name ];
          errors = condition_errors mechanism record;
          memberships = [ membership ];
        };
      device_translation =
        record:
        let
          static = record.condition == null;
          static_access = {
            inherit (record) kind_name;
            accounts = [ record.principal.name ];
          };
          session_access = {
            inherit (record) kind_name;
            inherit session_marker;
          };
          mechanism_name =
            if static then "device_group" else "session_access_control_list";
          access = if static then static_access else session_access;
          session_errors = condition_errors session_mechanism record;
        in
        {
          mechanisms = [ mechanism_name ];
          errors = optionals (!static) session_errors;
          accesses = [ access ];
        };
      covering_realizations =
        record: action:
        let
          covering =
            realization:
            realization.resource_name == record.resource_name
            && elem action realization.actions;
        in
        filter covering realizations;
      group_translation =
        record: action_realizations:
        let
          group_realizations = filter group_realization action_realizations;
          groups = unique (map realization_group group_realizations);
          membership = group: {
            inherit group;
            account = record.principal.name;
          };
        in
        {
          mechanisms = [ "group" ];
          errors = condition_errors group_mechanism record;
          memberships = map membership groups;
        };
      bus_translation =
        record: action_realizations:
        let
          message_realizations = filter message_realization action_realizations;
          action_messages = concatMap realization_messages message_realizations;
          bus_access = {
            accounts = [ record.principal.name ];
            messages = unique action_messages;
          };
        in
        {
          mechanisms = [ "bus_policy" ];
          errors = condition_errors bus_mechanism record;
          bus_accesses = [ bus_access ];
        };
      realization_translation =
        record: realized_actions:
        let
          action_realizations = concatMap (covering_realizations record) realized_actions;
          group_presence = any group_realization action_realizations;
          message_presence = any message_realization action_realizations;
          elevation_realizations = filter elevation_realization action_realizations;
          realization_elevation = realization: realization.elevation;
          elevations = unique (map realization_elevation elevation_realizations);
          identity_realizations = filter identity_realization action_realizations;
          identity_presence = identity_realizations != [ ];
        in
        optional group_presence (group_translation record action_realizations)
        ++ optional message_presence (bus_translation record action_realizations)
        ++ map (elevation_translation record) elevations
        ++ optional identity_presence (
          identity_translation record identity_realizations
        );
      tree_translation =
        record:
        let
          permissions = concatMapStrings tree_permission record.actions;
          owner_account = record.resource_owner.account_name or "root";
          tree_access = {
            path = record.resource_path;
            account = record.principal.name;
            owner = owner_account;
            inherit permissions;
          };
        in
        {
          mechanisms = [ "file_access_control_list" ];
          errors = condition_errors tree_mechanism record;
          trees = [ tree_access ];
        };
      absence_translation =
        record:
        let
          absence_error =
            action:
            error.absence.mechanism {
              inherit (record) path resource_name kind_name;
              action_name = action;
            };
        in
        {
          errors = map absence_error record.actions;
        };
      platform_translation =
        record:
        let
          identities = action_table.resource_identities record.kind_name;
          device = elem record.kind_name permission.resource.kind.device_names;
          rule_presence = authority_presence record || identities != null;
          device_presence = device && identities == null;
          tree_presence = record.kind_name == "file_tree" && record.resource_path != null;
          absence_presence = !(rule_presence || device_presence || tree_presence);
        in
        optional rule_presence (table_translation record identities)
        ++ optional device_presence (device_translation record)
        ++ optional tree_presence (tree_translation record)
        ++ optional absence_presence (absence_translation record);
      translation =
        record:
        let
          stated_mechanisms = record.mechanisms or [ ];
          service_realization = stated_mechanisms != [ ];
          realized_action = action: covering_realizations record action != [ ];
          remaining_action =
            action: authority_presence record || !(realized_action action);
          realized_actions = filter realized_action record.actions;
          remaining_actions = filter remaining_action record.actions;
          remaining_record = record // {
            actions = remaining_actions;
          };
          realization_parts = optionals (realized_actions != [ ]) (
            realization_translation record realized_actions
          );
          remaining_parts = optionals (remaining_actions != [ ]) (
            platform_translation remaining_record
          );
          platform_parts = remaining_parts ++ realization_parts;
          service_parts = [ { mechanisms = stated_mechanisms; } ];
          parts = if service_realization then service_parts else platform_parts;
          joined_parts = zipAttrsWith concatenation ([ blank_translation ] ++ parts);
        in
        joined_parts // { inherit record; };
      translations = map translation effective_grants;
      translation_values = name: concatLists (catAttrs name translations);
      contributed_identities = concatMap realization_identities realizations;
      rules_text = rules.text {
        grant_rules = translation_values "rules";
        governed_identities = unique (governed_identities ++ contributed_identities);
        inherit (settings.confirmation) retention;
      };
      rules_file = writeText "10-grants.rules" rules_text;
      factor_errors = permission.factor_errors {
        authorization = node;
        names = factor_names;
        key = factor_key;
      };
      need_errors = permission.need.errors {
        authorization = node;
        inherit needs;
      };
      translation_errors = translation_values "errors";
      tree_accesses = translation_values "trees";
      tree_program = writeShellApplication {
        name = "file-tree-access";
        runtimeInputs = [
          acl
          coreutils
          findutils
          util-linux
        ];
        text = tree_script.text tree_accesses;
      };
      tree_invocation = process.invocation "${tree_program}/bin/file-tree-access" [ ];
      tree_step = process.step "file_tree_access" tree_invocation {
        predecessors = [ "activation" ];
      };
      rule_combinations = translation_values "combinations";
      polkit_conjunction = elem "conjunction" rule_combinations;
      polkit_combination =
        if polkit_conjunction then "conjunction" else "alternative";
    in
    {
      interface = {
        grants = map grant_record translations;
        mechanism = polkit_mechanism;
      };
      errors = factor_errors ++ need_errors ++ translation_errors;
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [
            {
              name = "polkit";
              log.name = "polkit";
              invocation = daemon_invocation;
              dependencies = [ ports.flavors.services.message_bus ];
              readiness = daemon_readiness;
            }
          ];
        })
        (contribution ports.flavors.services.message_bus {
          providers = [ polkit.out ];
          access = translation_values "bus_accesses";
        })
        (contribution ports.flavors.security.authentication.stack {
          services = [
            {
              name = "polkit-1";
              session = null;
              factor_combination = polkit_combination;
            }
          ];
        })
        (contribution ports.flavors.hardware.devices {
          access = translation_values "accesses";
        })
        (contribution ports.flavors.base.hierarchy {
          service_accounts = [ { name = "polkituser"; } ];
          memberships = translation_values "memberships";
          steps.transition = [ tree_step ];
          configuration_files = [
            {
              path = "/etc/polkit-1/rules.d/10-grants.rules";
              source = "${rules_file}";
            }
          ];
          programs = [ polkit.out ] ++ providers;
          privileged_programs = [
            {
              path = "/usr/lib/polkit-1/polkit-agent-helper-1";
              source = "${polkit.out}/lib/polkit-1/polkit-agent-helper-1";
            }
            {
              path = "/usr/bin/pkexec";
              source = "${polkit.bin}/bin/pkexec";
            }
          ];
        })
      ];
    };
}

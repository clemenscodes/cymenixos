{ core }:
let
  inherit (core) authentication permission;
  inherit (core.module_system) type;
  audio = permission.resource {
    name = "audio";
    kind = permission.resource.kind {
      name = "audio";
      actions = [ "use" ];
    };
  };
  container_engine = permission.resource {
    name = "container_engine";
    kind = permission.resource.kind {
      name = "service_endpoint";
      actions = [
        "use"
        "administer"
      ];
      escalations = [ "administer" ];
    };
  };
  public_tree = permission.resource {
    name = "public";
    kind = permission.resource.kind {
      name = "file_tree";
      actions = [
        "read"
        "write"
        "execute"
      ];
    };
    owner = permission.owner.account "alice";
  };
  audio_use = permission.grant audio [ "use" ] { };
  present_audio = permission.grant audio [ "use" ] {
    condition = permission.condition.presence;
  };
  desktop = permission.role "desktop" [ present_audio ];
  administration = permission.grant container_engine [ "administer" ];
  acknowledgement = permission.acknowledgement.machine_authority;
  authorization = {
    accounts.alice = {
      roles = [ desktop ];
      grants = [ (permission.grant audio [ "record" ] { }) ];
    };
  };
  authorization_path = [
    "flavors"
    "desktop"
    "security"
    "authorization"
  ];
  specification_errors =
    value:
    type.specification_errors {
      type = permission.structures.authorization;
      inherit value;
      path = authorization_path;
    };
  factor_key = "flavors.(flavor).security.authentication.factors.(factor)";
  confirmation = permission.condition.authentication (
    authentication.conjunction [
      (authentication.factor "phrase")
      (authentication.factor "token")
    ]
  );
  alice = permission.principal.account "alice";
  alice_path = [
    "accounts"
    "alice"
  ];
  principal_name = record: "${record.principal.variant} ${record.principal.name}";
  sunshine_capture = permission.need {
    principal = permission.principal.service_identity "sunshine";
    resource = container_engine;
    actions = [ "administer" ];
  };
  desktop_key = "flavors.(flavor).session.desktop";
  audio_need = permission.need {
    principal = alice;
    role_key = desktop_key;
    resource = audio;
    actions = [ "use" ];
  };
  account_need_errors =
    authorization:
    permission.need.errors {
      inherit authorization;
      needs = [ audio_need ];
    };
  condition_errors =
    condition:
    type.specification_errors {
      type = permission.structures.condition;
      value = condition;
      path = [ "condition" ];
    };
  owner_errors =
    owner:
    map (stated_error: stated_error.variant) (
      type.specification_errors {
        type = permission.structures.owner;
        value = owner;
        path = [ ];
      }
    );
  need_specification_errors =
    need:
    map (error: error.path) (
      type.specification_errors {
        type = permission.structures.work;
        value.needs = [ need ];
        path = [ ];
      }
    );
  polkit = permission.mechanism {
    name = "polkit";
    predicates = [
      "presence"
      "origin_seat"
      "origin_network"
    ];
    requirements = [ "authentication" ];
  };
  sudo = permission.mechanism {
    name = "sudo";
    requirements = [ "authentication" ];
  };
  static_group = permission.mechanism { name = "static_group"; };
  enforcement_path = [
    "accounts"
    "clemens"
    "grants"
    0
    "condition"
  ];
  enforcement =
    mechanism: condition:
    permission.mechanism.enforcement_errors {
      inherit mechanism condition;
      path = enforcement_path;
    };
  guarded_authorization.accounts.clemens.grants = [
    (administration {
      inherit acknowledgement;
      condition = permission.condition.conjunction [
        permission.condition.origin_seat
        confirmation
      ];
    })
  ];
in
[
  {
    name = "an action the resource kind lacks is an action absence";
    outcome = permission.errors { inherit authorization; };
    expectation = [
      {
        variant = "action_absence";
        path = [
          "accounts"
          "alice"
          "grants"
          0
          "actions"
          0
        ];
        kind_name = "audio";
        action_name = "record";
      }
    ];
  }
  {
    name = "an unacknowledged escalation is an acknowledgement absence";
    outcome = permission.errors {
      authorization.accounts.clemens.grants = [ (administration { }) ];
    };
    expectation = [
      {
        variant = "acknowledgement_absence";
        path = [
          "accounts"
          "clemens"
          "grants"
          0
          "actions"
          0
        ];
        kind_name = "service_endpoint";
        action_name = "administer";
      }
    ];
  }
  {
    name = "a grant of an escalation with its acknowledgement is no error";
    outcome = permission.errors {
      authorization.accounts.clemens.grants = [
        (administration { inherit acknowledgement; })
      ];
    };
    expectation = [ ];
  }
  {
    name = "an account granting a machine resource is an ownership mismatch";
    outcome = permission.errors {
      authorization.accounts.bob.grants = [ audio_use ];
      grantor = permission.owner.account "alice";
    };
    expectation = [
      {
        variant = "ownership_mismatch";
        path = [
          "accounts"
          "bob"
          "grants"
          0
          "resource"
        ];
        resource_name = "audio";
        owner = {
          variant = "machine";
        };
        grantor = {
          variant = "account";
          account_name = "alice";
        };
      }
    ];
  }
  {
    name = "an account grants a tree of files it owns";
    outcome = permission.errors {
      authorization.accounts.bob.grants = [
        (permission.grant public_tree [ "read" ] { })
      ];
      grantor = permission.owner.account "alice";
    };
    expectation = [ ];
  }
  {
    name = "the machine granting a tree of files of an account is an ownership mismatch";
    outcome = map core.error.description (
      permission.errors {
        authorization.accounts.bob.grants = [
          (permission.grant public_tree [ "read" ] { })
        ];
      }
    );
    expectation = [
      (
        "accounts.bob.grants[0].resource: resource public belongs to "
        + "account alice, not the machine"
      )
    ];
  }
  {
    name = "the specification refuses the machine granting a tree of an account";
    outcome = map (stated_error: stated_error.variant) (specification_errors {
      accounts.bob.grants = [
        (permission.grant public_tree [ "read" ] { })
      ];
    });
    expectation = [ "ownership_mismatch" ];
  }
  {
    name = "the specification yields its errors at the path of the settings";
    outcome = specification_errors authorization;
    expectation = [
      {
        variant = "action_absence";
        path = authorization_path ++ [
          "accounts"
          "alice"
          "grants"
          0
          "actions"
          0
        ];
        kind_name = "audio";
        action_name = "record";
      }
    ];
  }
  {
    name = "the specification of no accounts yields no error";
    outcome = specification_errors { };
    expectation = [ ];
  }
  {
    name = "the effective grants of an account name the role of every grant";
    outcome = permission.grant.effective_records { inherit authorization; };
    expectation = [
      {
        principal = alice;
        resource_name = "audio";
        kind_name = "audio";
        actions = [ "record" ];
        condition = null;
        role_name = null;
        mechanisms = [ ];
        resource_path = null;
        resource_owner.variant = "machine";
        path = alice_path ++ [
          "grants"
          0
        ];
      }
      {
        principal = alice;
        resource_name = "audio";
        kind_name = "audio";
        actions = [ "use" ];
        condition = permission.condition.presence;
        role_name = "desktop";
        mechanisms = [ ];
        resource_path = null;
        resource_owner.variant = "machine";
        path = alice_path ++ [
          "roles"
          0
          "grants"
          0
        ];
      }
    ];
  }
  {
    name = "the need of a service identity is an effective grant of it";
    outcome = map principal_name (
      permission.grant.effective_records {
        authorization = { };
        needs = [ sunshine_capture ];
      }
    );
    expectation = [ "service_identity sunshine" ];
  }
  {
    name = "a need names no mechanism unless its adapter states some";
    outcome = sunshine_capture.mechanisms;
    expectation = [ ];
  }
  {
    name = "an effective grant of a need states its mechanisms";
    outcome = map (record: record.mechanisms) (
      permission.grant.effective_records {
        authorization = { };
        needs = [ (sunshine_capture // { mechanisms = [ "group" ]; }) ];
      }
    );
    expectation = [ [ "group" ] ];
  }
  {
    name = "an unacknowledged escalation a service needs is an error";
    outcome = permission.need.errors {
      authorization = { };
      needs = [ sunshine_capture ];
    };
    expectation = [
      {
        variant = "acknowledgement_absence";
        path = [
          "service_identities"
          "sunshine"
          "acknowledgement"
        ];
        kind_name = "service_endpoint";
        action_name = "administer";
      }
    ];
  }
  {
    name = "the operator acknowledges the escalations a service needs";
    outcome = permission.need.errors {
      authorization.service_identities.sunshine = {
        inherit acknowledgement;
      };
      needs = [ sunshine_capture ];
    };
    expectation = [ ];
  }
  {
    name = "a service needing a tree of files of an account is an ownership mismatch";
    outcome = permission.need.errors {
      authorization = { };
      needs = [
        (permission.need {
          principal = permission.principal.service_identity "mpd";
          resource = public_tree;
          actions = [ "read" ];
        })
      ];
    };
    expectation = [
      {
        variant = "ownership_mismatch";
        path = [
          "service_identities"
          "mpd"
          "resource"
        ];
        resource_name = "public";
        owner = {
          variant = "account";
          account_name = "alice";
        };
        grantor = {
          variant = "machine";
        };
      }
    ];
  }
  {
    name = "an account lets a service need a tree of files it owns";
    outcome = permission.need.errors {
      authorization = { };
      grantor = permission.owner.account "alice";
      needs = [
        (permission.need {
          principal = permission.principal.service_identity "mpd";
          resource = public_tree;
          actions = [ "read" ];
        })
      ];
    };
    expectation = [ ];
  }
  {
    name = "a need of an action its kind lacks is an action absence";
    outcome = map (error: error.variant) (
      permission.need.errors {
        authorization = { };
        needs = [
          (permission.need {
            principal = permission.principal.service_identity "mpd";
            resource = audio;
            actions = [ "record" ];
          })
        ];
      }
    );
    expectation = [ "action_absence" ];
  }
  {
    name = "a role needs a grant its account has through a role";
    outcome = account_need_errors { accounts.alice.roles = [ desktop ]; };
    expectation = [ ];
  }
  {
    name = "a role needs a grant its account has under a condition";
    outcome = account_need_errors {
      accounts.alice.grants = [ present_audio ];
    };
    expectation = [ ];
  }
  {
    name = "a role whose account lacks the grant is a grant absence";
    outcome = account_need_errors {
      accounts.bob.grants = [ audio_use ];
    };
    expectation = [
      {
        variant = "grant_absence";
        path = alice_path ++ [ "grants" ];
        account_name = "alice";
        role_key = desktop_key;
        resource_name = "audio";
        action_name = "use";
      }
    ];
  }
  {
    name = "a role needs every action it names of the grants of its account";
    outcome = map (error: error.action_name) (
      permission.need.errors {
        authorization.accounts.alice.grants = [ audio_use ];
        needs = [
          (permission.need {
            principal = alice;
            role_key = desktop_key;
            resource = container_engine;
            actions = [
              "use"
              "administer"
            ];
          })
        ];
      }
    );
    expectation = [
      "use"
      "administer"
    ];
  }
  {
    name = "the need of a service of the same name covers no need of an account";
    outcome = map (error: error.variant) (
      permission.need.errors {
        authorization = { };
        needs = [
          (permission.need {
            principal = permission.principal.service_identity "alice";
            resource = audio;
            actions = [ "use" ];
          })
          audio_need
        ];
      }
    );
    expectation = [ "grant_absence" ];
  }
  {
    name = "the need of an account is no effective grant";
    outcome = permission.grant.effective_records {
      authorization = { };
      needs = [ audio_need ];
    };
    expectation = [ ];
  }
  {
    name = "a need of an account states the role that needs it";
    outcome = need_specification_errors (audio_need // { role_key = null; });
    expectation = [
      [
        "needs"
        0
        "role_key"
      ]
    ];
  }
  {
    name = "a need of an account names no mechanism";
    outcome = need_specification_errors (
      audio_need // { mechanisms = [ "group" ]; }
    );
    expectation = [
      [
        "needs"
        0
        "mechanisms"
      ]
    ];
  }
  {
    name = "a need of a service names no role";
    outcome = need_specification_errors (
      sunshine_capture // { role_key = desktop_key; }
    );
    expectation = [
      [
        "needs"
        0
        "role_key"
      ]
    ];
  }
  {
    name = "the resources of the machine state their kinds";
    outcome = permission.resources.graphics;
    expectation = {
      name = "graphics";
      kind = {
        name = "graphics";
        actions = [
          "use"
          "capture"
        ];
        escalations = [ "capture" ];
      };
      owner.variant = "machine";
    };
  }
  {
    name = "the creation of an input device is an escalation";
    outcome = permission.resources.input_device_creation.kind;
    expectation = {
      name = "input_device_creation";
      actions = [ "create" ];
      escalations = [ "create" ];
    };
  }
  {
    name = "the realtime scheduling is a resource to use without escalation";
    outcome = permission.resources.realtime_scheduling.kind;
    expectation = {
      name = "realtime_scheduling";
      actions = [ "use" ];
      escalations = [ ];
    };
  }
  {
    name = "a controller of lights is a resource to use without escalation";
    outcome = permission.resources.lighting_controller.kind;
    expectation = {
      name = "lighting_controller";
      actions = [ "use" ];
      escalations = [ ];
    };
  }
  {
    name = "the use of a raw bus of the system board is an escalation";
    outcome = permission.resources.inter_integrated_circuit_bus.kind;
    expectation = {
      name = "inter_integrated_circuit_bus";
      actions = [ "use" ];
      escalations = [ "use" ];
    };
  }
  {
    name = "listening on the network is no escalation";
    outcome = permission.resources.network.kind;
    expectation = {
      name = "network";
      actions = [ "listen" ];
      escalations = [ ];
    };
  }
  {
    name = "the trusted platform module is a device of the machine to use";
    outcome = permission.resources.trusted_platform_module;
    expectation = {
      name = "trusted_platform_module";
      kind = {
        name = "trusted_platform_module";
        actions = [ "use" ];
        escalations = [ ];
      };
      owner.variant = "machine";
    };
  }
  {
    name = "the settings of keyboards and pointers and the bridges of buses are devices to use";
    outcome = map (name: permission.resources.${name}.kind) [
      "keyboard_configuration"
      "pointer_configuration"
      "bus_bridge"
    ];
    expectation =
      map
        (name: {
          inherit name;
          actions = [ "use" ];
          escalations = [ ];
        })
        [
          "keyboard_configuration"
          "pointer_configuration"
          "bus_bridge"
        ];
  }
  {
    name = "every service endpoint of the machine is a resource";
    outcome = map (name: permission.resources.${name}.kind.name) [
      "hypervisor"
      "container_engine"
      "bluetooth"
      "package_store"
      "seat"
    ];
    expectation = [
      "service_endpoint"
      "service_endpoint"
      "service_endpoint"
      "service_endpoint"
      "service_endpoint"
    ];
  }
  {
    name = "to act with the authority of the machine is an escalation";
    outcome = permission.resource.kinds.machine_authority.escalations;
    expectation = [ "act" ];
  }
  {
    name = "an escalation of the machine authority needs its acknowledgement";
    outcome = map (error: error.variant) (
      permission.errors {
        authorization.accounts.clemens.grants = [
          (permission.grant permission.resources.machine_authority [ "act" ] { })
        ];
      }
    );
    expectation = [ "acknowledgement_absence" ];
  }
  {
    name = "a mechanism enforces its predicates anywhere in a condition";
    outcome = enforcement polkit (
      permission.condition.disjunction [
        permission.condition.presence
        (permission.condition.negation permission.condition.origin_network)
      ]
    );
    expectation = [ ];
  }
  {
    name = "a mechanism enforces a requirement in the outer conjunction";
    outcome = enforcement polkit (
      permission.condition.conjunction [
        permission.condition.origin_seat
        (permission.condition.conjunction [ confirmation ])
      ]
    );
    expectation = [ ];
  }
  {
    name = "a requirement inside a disjunction is an enforcement absence";
    outcome = enforcement polkit (
      permission.condition.disjunction [
        permission.condition.origin_seat
        confirmation
      ]
    );
    expectation = [
      {
        variant = "enforcement_absence";
        path = enforcement_path ++ [
          "conditions"
          1
        ];
        condition_variant = "authentication";
        mechanism_name = "polkit";
      }
    ];
  }
  {
    name = "a condition the mechanism does not know is an enforcement absence";
    outcome = enforcement sudo (
      permission.condition.conjunction [
        permission.condition.origin_seat
        confirmation
      ]
    );
    expectation = [
      {
        variant = "enforcement_absence";
        path = enforcement_path ++ [
          "conditions"
          0
        ];
        condition_variant = "origin_seat";
        mechanism_name = "sudo";
      }
    ];
  }
  {
    name = "presence through a static group is an enforcement absence";
    outcome = map (error: error.condition_variant) (
      enforcement static_group permission.condition.presence
    );
    expectation = [ "presence" ];
  }
  {
    name = "a condition reads as the text a person reads";
    outcome = permission.condition.description (
      permission.condition.conjunction [
        permission.condition.origin_seat
        confirmation
      ]
    );
    expectation =
      "from a seat of the machine and after an authentication "
      + "through phrase and token";
  }
  {
    name = "a nested conjunction or disjunction reads in parentheses";
    outcome = permission.condition.description (
      permission.condition.disjunction [
        permission.condition.presence
        (permission.condition.negation (
          permission.condition.conjunction [
            permission.condition.origin_network
            permission.condition.origin_seat
          ]
        ))
      ]
    );
    expectation =
      "in an active local session or not "
      + "(over the network and from a seat of the machine)";
  }
  {
    name = "the variants of a condition name every condition inside it";
    outcome = permission.condition.variant_names (
      permission.condition.conjunction [
        permission.condition.origin_seat
        confirmation
      ]
    );
    expectation = [
      "conjunction"
      "origin_seat"
      "authentication"
    ];
  }
  {
    name = "no condition has no variant";
    outcome = permission.condition.variant_names null;
    expectation = [ ];
  }
  {
    name = "a grant without a condition needs no enforcement";
    outcome = enforcement static_group null;
    expectation = [ ];
  }
  {
    name = "a negation is a condition of a single condition";
    outcome = permission.condition.negation permission.condition.origin_network;
    expectation = {
      variant = "negation";
      conditions = [ { variant = "origin_network"; } ];
    };
  }
  {
    name = "a condition whose policy names stated factors has no factor errors";
    outcome = permission.factor_errors {
      authorization = guarded_authorization;
      names = [
        "phrase"
        "token"
      ];
      key = factor_key;
    };
    expectation = [ ];
  }
  {
    name = "a factor no entry states is an entry absence at its path";
    outcome = permission.factor_errors {
      authorization = guarded_authorization;
      names = [ "phrase" ];
      key = factor_key;
    };
    expectation = [
      {
        variant = "entry_absence";
        path = [
          "accounts"
          "clemens"
          "grants"
          0
          "condition"
          "conditions"
          1
          "policy"
          "policies"
          1
          "factor"
        ];
        key = factor_key;
        entry_name = "token";
      }
    ];
  }
  {
    name = "a grant without a condition names no factor";
    outcome = permission.factor_errors {
      inherit authorization;
      names = [ ];
      key = factor_key;
    };
    expectation = [ ];
  }
  {
    name = "a flavor without factors refuses every factor a condition names";
    outcome = map (error: error.entry_name) (
      permission.factor_errors {
        authorization = guarded_authorization;
        names = [ ];
        key = factor_key;
      }
    );
    expectation = [
      "phrase"
      "token"
    ];
  }
  {
    name = "an authorization receives no realization of a group by default";
    outcome =
      (core.module_system.filling {
        type = permission.structures.work;
        value = { };
      }).realizations;
    expectation = [ ];
  }
  {
    name = "a realization names a resource and its actions";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = permission.structures.work;
        value.realizations = [ { resource_name = "container_engine"; } ];
      }
    );
    expectation = [ "field_absence" ];
  }
  {
    name = "a conjunction of factors combines a factor with the password";
    outcome = permission.condition.factor_combination (
      permission.condition.conjunction [
        permission.condition.origin_seat
        confirmation
      ]
    );
    expectation = "conjunction";
  }
  {
    name = "a disjunction of factors lets either suffice";
    outcome = permission.condition.factor_combination (
      permission.condition.authentication (
        authentication.disjunction [
          (authentication.factor "phrase")
          (authentication.factor "token")
        ]
      )
    );
    expectation = "alternative";
  }
  {
    name = "a threshold of two factors combines a factor with the password";
    outcome = permission.condition.factor_combination (
      permission.condition.authentication (
        authentication.threshold 2 [
          (authentication.factor "phrase")
          (authentication.factor "token")
          (authentication.factor "rescue")
        ]
      )
    );
    expectation = "conjunction";
  }
  {
    name = "a conjunction of two authentications combines both factors";
    outcome = permission.condition.factor_combination (
      permission.condition.conjunction [
        (permission.condition.authentication (authentication.factor "phrase"))
        (permission.condition.authentication (authentication.factor "token"))
      ]
    );
    expectation = "conjunction";
  }
  {
    name = "a disjunction of policies with a single factor lets either suffice";
    outcome = permission.condition.factor_combination (
      permission.condition.authentication (
        authentication.disjunction [
          (authentication.conjunction [
            (authentication.factor "phrase")
            (authentication.factor "token")
          ])
          (authentication.factor "phrase")
        ]
      )
    );
    expectation = "alternative";
  }
  {
    name = "a disjunction of conditions with a single factor lets either suffice";
    outcome = permission.condition.factor_combination (
      permission.condition.disjunction [
        confirmation
        (permission.condition.authentication (authentication.factor "token"))
      ]
    );
    expectation = "alternative";
  }
  {
    name = "a disjunction beside a condition without authentication keeps the joint policy";
    outcome = permission.condition.factor_combination (
      permission.condition.disjunction [
        confirmation
        permission.condition.presence
      ]
    );
    expectation = "conjunction";
  }
  {
    name = "a negated authentication lets either suffice";
    outcome = permission.condition.factor_combination (
      permission.condition.negation confirmation
    );
    expectation = "alternative";
  }
  {
    name = "no condition lets either suffice";
    outcome = permission.condition.factor_combination null;
    expectation = "alternative";
  }
  {
    name = "a tree of files is a resource of its owner at its path";
    outcome = permission.resource.file_tree {
      name = "public";
      path = "/home/alice/public";
      owner = permission.owner.account "alice";
    };
    expectation = {
      name = "public";
      kind = permission.resource.kinds.file_tree;
      owner = {
        variant = "account";
        account_name = "alice";
      };
      path = "/home/alice/public";
    };
  }
  {
    name = "an effective grant of a tree of files states its path and its owner";
    outcome = map (record: { inherit (record) resource_path resource_owner; }) (
      permission.grant.effective_records {
        authorization.accounts.bob.grants = [
          (permission.grant (permission.resource.file_tree {
            name = "public";
            path = "/home/alice/public";
            owner = permission.owner.account "alice";
          }) [ "read" ] { })
        ];
      }
    );
    expectation = [
      {
        resource_path = "/home/alice/public";
        resource_owner = {
          variant = "account";
          account_name = "alice";
        };
      }
    ];
  }
  {
    name = "a condition of presence states nothing beside its variant";
    outcome = condition_errors {
      variant = "presence";
      conditions = [ permission.condition.origin_seat ];
    };
    expectation = [
      {
        variant = "variant_field_excess";
        path = [
          "condition"
          "conditions"
        ];
        structure_name = "condition";
        variant_name = "presence";
      }
    ];
  }
  {
    name = "an authentication states its policy";
    outcome = map core.error.description (condition_errors {
      variant = "authentication";
    });
    expectation = [
      "condition.policy: condition of variant authentication requires this field"
    ];
  }
  {
    name = "an authentication states a policy and no conditions";
    outcome = map (stated_error: stated_error.path) (
      condition_errors (
        confirmation // { conditions = [ permission.condition.presence ]; }
      )
    );
    expectation = [
      [
        "condition"
        "conditions"
      ]
    ];
  }
  {
    name = "a negation negates exactly one condition";
    outcome = map core.error.description (condition_errors {
      variant = "negation";
      conditions = [
        permission.condition.presence
        permission.condition.origin_seat
      ];
    });
    expectation = [
      (
        "condition.conditions: condition of variant negation combines "
        + "exactly one condition, found 2"
      )
    ];
  }
  {
    name = "a conjunction combines at least two conditions";
    outcome = map (stated_error: stated_error.variant) (
      condition_errors (
        permission.condition.conjunction [ permission.condition.presence ]
      )
    );
    expectation = [ "member_count_mismatch" ];
  }
  {
    name = "a disjunction states no policy";
    outcome = map (stated_error: stated_error.path) (
      condition_errors (
        permission.condition.disjunction [
          permission.condition.presence
          permission.condition.origin_seat
        ]
        // {
          inherit (confirmation) policy;
        }
      )
    );
    expectation = [
      [
        "condition"
        "policy"
      ]
    ];
  }
  {
    name = "a condition inside a condition is checked as well";
    outcome = map (stated_error: stated_error.path) (
      condition_errors (
        permission.condition.disjunction [
          permission.condition.presence
          (permission.condition.conjunction [ permission.condition.origin_seat ])
        ]
      )
    );
    expectation = [
      [
        "condition"
        "conditions"
        1
        "conditions"
      ]
    ];
  }
  {
    name = "a well formed condition has no specification error";
    outcome = condition_errors (
      permission.condition.conjunction [
        permission.condition.origin_seat
        (permission.condition.negation permission.condition.origin_network)
        confirmation
      ]
    );
    expectation = [ ];
  }
  {
    name = "an owner of the variant account names its account";
    outcome = owner_errors { variant = "account"; };
    expectation = [ "variant_field_absence" ];
  }
  {
    name = "the machine as an owner names no account";
    outcome = owner_errors {
      variant = "machine";
      account_name = "alice";
    };
    expectation = [ "variant_field_excess" ];
  }
  {
    name = "an owner of the variant account with its account is no error";
    outcome = owner_errors (permission.owner.account "alice");
    expectation = [ ];
  }
  {
    name = "a need of an account without its role is a field absence of its variant";
    outcome = map core.error.description (
      type.specification_errors {
        type = permission.structures.work;
        value.needs = [ (audio_need // { role_key = null; }) ];
        path = [ ];
      }
    );
    expectation = [
      "needs[0].role_key: need of variant account requires this field"
    ];
  }
  {
    name = "a policy inside a policy reads in parentheses";
    outcome = permission.condition.description (
      permission.condition.authentication (
        authentication.threshold 1 [
          (authentication.factor "phrase")
          (authentication.conjunction [
            (authentication.factor "token")
            (authentication.factor "rescue")
          ])
        ]
      )
    );
    expectation = "after an authentication through 1 of phrase, (token and rescue)";
  }
]

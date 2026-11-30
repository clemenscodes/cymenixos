{ core }:
let
  inherit (core) authentication;
  inherit (core.module_system)
    adapter
    cost
    port
    type
    ;
  policy = authentication.conjunction [
    (authentication.factor "phrase")
    (authentication.threshold 1 [ (authentication.factor "token") ])
  ];
  key = "system.storage.unlocking.factors.(factor)";
  factor_port = port { adapter_cost = cost.activation; };
  passphrase = adapter {
    port = factor_port;
    name = "passphrase";
    implementation = _: { };
  };
in
[
  {
    name = "a conjunction of a factor and a threshold conforms to the policy";
    outcome = type.errors {
      type = authentication.policy;
      value = policy;
    };
    expectation = [ ];
  }
  {
    name = "a factor names an entry of its collection";
    outcome = authentication.factor "phrase";
    expectation = {
      variant = "factor";
      factor = "phrase";
    };
  }
  {
    name = "a factor that is an adapter is no policy";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = authentication.policy;
        value = authentication.factor passphrase;
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a policy refuses a variant it does not know";
    outcome = map (entry: entry.variant) (
      type.errors {
        type = authentication.policy;
        value = {
          variant = "majority";
        };
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a policy whose factors are all entries has no factor errors";
    outcome = authentication.factor_errors {
      inherit policy key;
      names = [
        "phrase"
        "token"
      ];
      path = [ "policy" ];
    };
    expectation = [ ];
  }
  {
    name = "a factor that is no entry is an entry absence at its path";
    outcome = authentication.factor_errors {
      inherit policy key;
      names = [ "phrase" ];
      path = [ "policy" ];
    };
    expectation = [
      {
        variant = "entry_absence";
        path = [
          "policy"
          "policies"
          1
          "policies"
          0
          "factor"
        ];
        inherit key;
        entry_name = "token";
      }
    ];
  }
  {
    name = "a single factor is the only alternative of its policy";
    outcome = authentication.alternatives (authentication.factor "key");
    expectation = [ "key" ];
  }
  {
    name = "a disjunction of factors tries its factors in their order";
    outcome = authentication.alternatives (
      authentication.disjunction [
        (authentication.factor "key")
        (authentication.factor "phrase")
      ]
    );
    expectation = [
      "key"
      "phrase"
    ];
  }
  {
    name = "a conjunction has no alternatives";
    outcome = authentication.alternatives policy;
    expectation = null;
  }
  {
    name = "a factor names its factor";
    outcome = map (stated_error: stated_error.variant) (
      core.module_system.type.specification_errors {
        type = authentication.policy;
        value.variant = "factor";
        path = [ ];
      }
    );
    expectation = [ "variant_field_absence" ];
  }
  {
    name = "a conjunction combines at least two policies";
    outcome = map core.error.description (
      core.module_system.type.specification_errors {
        type = authentication.policy;
        value = authentication.conjunction [ (authentication.factor "phrase") ];
        path = [ "policy" ];
      }
    );
    expectation = [
      (
        "policy.policies: the authentication policy of the variant conjunction "
        + "combines at least two policies, and it states 1"
      )
    ];
  }
  {
    name = "a threshold requires between 1 and the count of its policies";
    outcome = map core.error.description (
      core.module_system.type.specification_errors {
        type = authentication.policy;
        value = authentication.threshold 3 [
          (authentication.factor "phrase")
          (authentication.factor "token")
        ];
        path = [ "policy" ];
      }
    );
    expectation = [
      (
        "policy.count: the threshold requires between 1 and 2 of its policies, "
        + "and it states 3"
      )
    ];
  }
  {
    name = "a disjunction names no factor of its own";
    outcome = map (stated_error: stated_error.path) (
      core.module_system.type.specification_errors {
        type = authentication.policy;
        value =
          authentication.disjunction [
            (authentication.factor "phrase")
            (authentication.factor "token")
          ]
          // {
            factor = "rescue";
          };
        path = [ ];
      }
    );
    expectation = [ [ "factor" ] ];
  }
  {
    name = "a well formed policy has no specification error";
    outcome = core.module_system.type.specification_errors {
      type = authentication.policy;
      value = authentication.threshold 1 [
        (authentication.factor "phrase")
        (authentication.conjunction [
          (authentication.factor "token")
          (authentication.factor "rescue")
        ])
      ];
      path = [ ];
    };
    expectation = [ ];
  }
]

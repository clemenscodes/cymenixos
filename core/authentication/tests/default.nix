{core}: let
  inherit (core) authentication;
  inherit (core.module_system) adapter type;
  passphrase = adapter {
    port = authentication.factor_port;
    name = "passphrase";
    implementation = _: {};
  };
  fido2 = adapter {
    port = authentication.factor_port;
    name = "fido2";
    implementation = _: {};
  };
  policy = authentication.conjunction [
    (authentication.factor (passphrase {}))
    (authentication.threshold 1 [(authentication.factor (fido2 {}))])
  ];
in [
  {
    name = "a conjunction of a factor and a threshold conforms to the policy";
    outcome = type.errors {
      type = authentication.policy;
      value = policy;
    };
    expectation = [];
  }
  {
    name = "a factor belongs to the machine";
    outcome = map (marker: marker.name) authentication.factor_port.markers;
    expectation = ["authority.machine"];
  }
  {
    name = "a policy refuses a variant it does not know";
    outcome = map (entry: entry.variant) (type.errors {
      type = authentication.policy;
      value = {variant = "majority";};
    });
    expectation = ["type_mismatch"];
  }
]

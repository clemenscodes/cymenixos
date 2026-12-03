{ cymenixos, ... }:
let
  inherit (cymenixos) authentication type;
  unlocking = import ../. {
    cymenixos = cymenixos // {
      ports = { };
    };
  };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = unlocking.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a policy and a recovery that name factors conform to the port";
    outcome = errors {
      policy = authentication.disjunction [
        (authentication.factor "key")
        (authentication.factor "token")
      ];
      recovery = authentication.factor "phrase";
    };
    expectation = [ ];
  }
  {
    name = "an unlocking without a policy misses a field";
    outcome = errors { recovery = authentication.factor "phrase"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "an unlocking has no recovery unless it states one";
    outcome = unlocking.settings.fields.recovery.default;
    expectation = null;
  }
]

{ cymenixos, ... }:
let
  inherit (builtins) filter head;
  inherit (cymenixos.packages) lib;
  inherit (lib)
    hasInfix
    hasPrefix
    splitString
    trim
    ;
  inherit (cymenixos) authentication permission;
  inherit (permission) condition;
  rules = import ../. { inherit cymenixos lib; };
  reboot = "org.freedesktop.login1.reboot";
  rules_text =
    grant_rules:
    rules.text {
      inherit grant_rules;
      governed_identities = [ reboot ];
      retention = "omission";
    };
  reboot_rule = rule_condition: {
    principal_name = "alice";
    identities = [ reboot ];
    condition = rule_condition;
  };
  rule_lines = rule: map trim (splitString "\n" (rules_text [ rule ]));
  prefixed_line =
    prefix: rule:
    let
      prefix_presence = hasPrefix prefix;
    in
    head (filter prefix_presence (rule_lines rule));
  test_line = prefixed_line "if (subject.user ==";
  result_line = prefixed_line "return polkit.Result.";
  reboot_test = ''["${reboot}"].indexOf(action.id) >= 0'';
  alice_test =
    test: ''if (subject.user == "alice" && ${reboot_test} && (${test})) {'';
  confirmation = condition.authentication (authentication.factor "phrase");
  nested_test = "subject.local && subject.active && (subject.local || !subject.local)";
  refusal_text = rules_text [ ];
in
[
  {
    name = "a grant without a condition allows its actions to its principal";
    outcome = test_line (reboot_rule null);
    expectation = alice_test "true";
  }
  {
    name = "presence requires an active local session of the subject";
    outcome = test_line (reboot_rule condition.presence);
    expectation = alice_test "subject.local && subject.active";
  }
  {
    name = "the origins test whether the session of the subject is local";
    outcome = test_line (
      reboot_rule (
        condition.disjunction [
          condition.origin_seat
          (condition.negation condition.origin_network)
        ]
      )
    );
    expectation = alice_test "subject.local || !(!subject.local)";
  }
  {
    name = "a nested condition keeps its own parentheses";
    outcome = test_line (
      reboot_rule (
        condition.conjunction [
          condition.presence
          (condition.disjunction [
            condition.origin_seat
            condition.origin_network
          ])
        ]
      )
    );
    expectation = alice_test nested_test;
  }
  {
    name = "a condition without an authentication allows at once";
    outcome = result_line (reboot_rule condition.presence);
    expectation = "return polkit.Result.YES;";
  }
  {
    name = "an authentication requests that the subject authenticate itself";
    outcome = result_line (
      reboot_rule (
        condition.conjunction [
          condition.origin_seat
          confirmation
        ]
      )
    );
    expectation = "return polkit.Result.AUTH_SELF;";
  }
  {
    name = "a grant of the machine authority allows every action";
    outcome = test_line {
      principal_name = "clemens";
      identities = null;
      condition = null;
    };
    expectation = ''if (subject.user == "clemens" && (true)) {'';
  }
  {
    name = "the last rule names every governed action";
    outcome = hasInfix ''var identities = ["${reboot}"];'' refusal_text;
    expectation = true;
  }
  {
    name = "the last rule refuses a governed action to every subject but root";
    outcome = hasInfix ''if (subject.user != "root" && identities'' refusal_text;
    expectation = true;
  }
  {
    name = "the last rule refuses";
    outcome = hasInfix "return polkit.Result.NO;" refusal_text;
    expectation = true;
  }
  {
    name = "a retention of the confirmation keeps an authentication for a while";
    outcome = trim (
      head (
        filter (hasPrefix "return polkit.Result.") (
          map trim (
            splitString "\n" (
              rules.text {
                grant_rules = [ (reboot_rule confirmation) ];
                governed_identities = [ reboot ];
                retention = "retention";
              }
            )
          )
        )
      )
    );
    expectation = "return polkit.Result.AUTH_SELF_KEEP;";
  }
]

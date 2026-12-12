{ cymenixos, lib }:
let
  inherit (builtins)
    concatStringsSep
    elem
    elemAt
    toJSON
    ;
  inherit (lib) concatMapStrings;
  inherit (cymenixos) permission;
  joined_predicate =
    separator: neutral: predicates:
    let
      joined = concatStringsSep separator predicates;
    in
    if predicates == [ ] then neutral else joined;
  predicate_composers = {
    presence = "subject.local && subject.active";
    origin_seat = "subject.local";
    origin_network = "!subject.local";
    authentication = _: "true";
    conjunction = joined_predicate " && " "true";
    disjunction = joined_predicate " || " "false";
    negation = members: "!(${elemAt members 0})";
  };
  predicate_text =
    condition:
    if condition == null then
      "true"
    else
      permission.condition.composition predicate_composers condition;
  confirmation_results = {
    omission = "polkit.Result.AUTH_SELF";
    retention = "polkit.Result.AUTH_SELF_KEEP";
  };
  result_text =
    retention: condition:
    let
      variant_names = permission.condition.variant_names condition;
      confirmation = elem "authentication" variant_names;
    in
    if confirmation then confirmation_results.${retention} else "polkit.Result.YES";
  identity_test =
    identities:
    if identities == null then
      ""
    else
      " && ${toJSON identities}.indexOf(action.id) >= 0";
  grant_rule =
    retention: rule:
    let
      principal_name = toJSON rule.principal_name;
      principal_test = "subject.user == ${principal_name}";
      identity_part = identity_test rule.identities;
      predicate = predicate_text rule.condition;
      result = result_text retention rule.condition;
    in
    ''
      polkit.addRule(function (action, subject) {
        if (${principal_test}${identity_part} && (${predicate})) {
          return ${result};
        }
      });
    '';
  refusal_rule = identities: ''
    polkit.addRule(function (action, subject) {
      var identities = ${toJSON identities};
      if (subject.user != "root" && identities.indexOf(action.id) >= 0) {
        return polkit.Result.NO;
      }
    });
  '';
in
{
  text =
    {
      grant_rules,
      retention,
      governed_identities,
    }:
    concatMapStrings (grant_rule retention) grant_rules
    + refusal_rule governed_identities;
}

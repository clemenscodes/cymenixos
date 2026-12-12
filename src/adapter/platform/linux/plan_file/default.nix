{
  packages,
}:
let
  inherit (builtins)
    concatMap
    elem
    filter
    length
    toJSON
    ;
  inherit (packages) cymenixos lib writeTextFile;
  inherit (lib) filterAttrs unique;
  value_presence = _: value: value != null;
  present_attributes = filterAttrs value_presence;
  invocation_document =
    invocation:
    present_attributes (
      invocation
      // {
        arguments = map present_attributes (invocation.arguments or [ ]);
      }
    );
  optional_document =
    value: if value == null then null else invocation_document value;
  step_document =
    step:
    present_attributes (
      step
      // {
        invocation = invocation_document step.invocation;
      }
    );
  plan_document =
    plan:
    present_attributes {
      steps = map step_document (plan.steps or [ ]);
      handoff = optional_document (plan.handoff or null);
      rescue = optional_document (plan.rescue or null);
    };
  plan_header = "#!${cymenixos}/bin/cymenixos plan\n";
  step_name = step: step.name;
  plan_errors =
    name: plan:
    let
      steps = plan.steps or [ ];
      names = map step_name steps;
      duplicate_names = unique (
        filter (candidate: length (filter (other: other == candidate) names) > 1) names
      );
      absent_predecessors = unique (
        filter (predecessor: !(elem predecessor names)) (
          concatMap (step: step.predecessors or [ ]) steps
        )
      );
    in
    map (duplicate: "plan ${name}: step ${duplicate} named twice") duplicate_names
    ++ map (
      predecessor:
      "plan ${name}: predecessor ${predecessor} names no step of the plan"
    ) absent_predecessors;
in
{
  program = cymenixos;
  executable =
    name: plan:
    let
      errors = plan_errors name plan;
    in
    if errors != [ ] then
      throw (builtins.concatStringsSep "\n" errors)
    else
      writeTextFile {
        inherit name;
        executable = true;
        text = plan_header + toJSON (plan_document plan);
      };
}

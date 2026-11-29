{
  packages,
  plan_program,
}: let
  inherit (packages) lib;
  present_attributes = lib.filterAttrs (_: value: value != null);
  invocation_document = invocation:
    present_attributes (invocation
      // {
        arguments = map present_attributes (invocation.arguments or []);
      });
  plan_document = plan:
    present_attributes {
      steps = map (step:
        present_attributes (step
          // {
            invocation = invocation_document step.invocation;
          }))
      (plan.steps or []);
      handoff =
        if (plan.handoff or null) == null
        then null
        else invocation_document plan.handoff;
      rescue =
        if (plan.rescue or null) == null
        then null
        else invocation_document plan.rescue;
    };
in {
  program = plan_program;
  executable = name: plan:
    packages.writeTextFile {
      inherit name;
      executable = true;
      text = "#!${plan_program}/bin/cymenixos-plan\n" + builtins.toJSON (plan_document plan);
    };
}

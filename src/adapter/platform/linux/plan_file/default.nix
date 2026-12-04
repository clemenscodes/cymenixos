{
  packages,
  transition_program,
}:
let
  inherit (builtins) toJSON;
  inherit (packages) lib writeTextFile;
  inherit (lib) filterAttrs;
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
  plan_header = "#!${transition_program}/bin/cymenixos plan\n";
in
{
  program = transition_program;
  executable =
    name: plan:
    writeTextFile {
      inherit name;
      executable = true;
      text = plan_header + toJSON (plan_document plan);
    };
}

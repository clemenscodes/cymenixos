{ core, packages, ... }:
let
  inherit (builtins)
    fromJSON
    elemAt
    head
    match
    ;
  inherit (core) process;
  plan_program = packages.writeShellScriptBin "cymenixos-plan" "";
  plan_file = import ../. { inherit packages plan_program; };
  root_step = process.program_step "root" "/bin/mount" [ "/dev/vda" ] [ ];
  plan = {
    steps = [ (root_step // { retry = null; }) ];
    handoff = process.invocation "/bin/switch_root" [ "/mnt" ];
  };
  executable = plan_file.executable "init" plan;
  parts = match "#!([^\n]*)\n(.*)" executable.text;
in
[
  {
    name = "a plan file names the executor of plans as its interpreter";
    outcome = head parts;
    expectation = "${plan_program}/bin/cymenixos-plan";
  }
  {
    name = "a plan file is the plan as JSON without the values that are none";
    outcome = fromJSON (elemAt parts 1);
    expectation = {
      steps = [
        {
          name = "root";
          invocation = {
            program = "/bin/mount";
            arguments = [
              {
                variant = "text";
                text = "/dev/vda";
              }
            ];
          };
          predecessors = [ ];
        }
      ];
      handoff = {
        program = "/bin/switch_root";
        arguments = [
          {
            variant = "text";
            text = "/mnt";
          }
        ];
      };
    };
  }
]

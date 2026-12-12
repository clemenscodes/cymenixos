{ core, packages, ... }:
let
  inherit (builtins)
    fromJSON
    elemAt
    head
    match
    ;
  inherit (core) process;
  cymenixos_stub = packages.writeShellScriptBin "cymenixos" "";
  plan_file = import ../. {
    packages = packages // {
      cymenixos = cymenixos_stub;
    };
  };
  root_step = process.program_step "root" "/bin/mount" [ "/dev/vda" ] [ ];
  plan = {
    steps = [ (root_step // { retry = null; }) ];
    handoff = process.invocation "/bin/switch_root" [ "/mnt" ];
  };
  executable = plan_file.executable "init" plan;
  parts = match "#!([^\n]*)\n(.*)" executable.text;
  refusal =
    steps:
    (builtins.tryEval
      (plan_file.executable "init" {
        inherit steps;
        handoff = null;
      }).text
    ).success;
  later_step = process.program_step "later" "/bin/true" [ ] [ "absent" ];
in
[
  {
    name =
      "a plan that names a step twice or a predecessor of no step fails its evaluation, instead"
      + " of a start that ends in a panic of the kernel";
    outcome = {
      twice = refusal [
        root_step
        root_step
      ];
      absent = refusal [ later_step ];
      whole = refusal [ root_step ];
    };
    expectation = {
      twice = false;
      absent = false;
      whole = true;
    };
  }
  {
    name = "a plan file names the command line with its request plan as its interpreter";
    outcome = head parts;
    expectation = "${cymenixos_stub}/bin/cymenixos plan";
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

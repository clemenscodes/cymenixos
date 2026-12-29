{
  coreutils,
  core,
  packages,
  stdenvNoCC,
}:
let
  inherit (core) process;
  invocation_program =
    import ../../../../src/adapter/system/platform/linux/invocation_program
      { inherit packages process; };
  word_step =
    word:
    process.invocation "${coreutils}/bin/env" [
      "echo"
      word
    ];
  failure = process.invocation "${coreutils}/bin/false" [ ];
  omission = failure // {
    necessity = "none";
    retry = {
      interval.milliseconds = 100;
      time_bound.milliseconds = 300;
    };
  };
  handoff = word_step "handoff";
  rescue = word_step "rescue";
  start =
    failed_invocation:
    invocation_program.executable {
      name = "start";
      invocations = [
        failed_invocation
        (word_step "next")
      ];
      inherit handoff rescue;
    };
  switch = invocation_program.executable {
    name = "switch";
    invocations = [
      omission
      (word_step "next")
    ];
  };
in
stdenvNoCC.mkDerivation {
  name = "step_necessity";
  dontUnpack = true;
  nativeBuildInputs = [ coreutils ];
  buildPhase = ''
    runHook preBuild
    bash ${./step_necessity.sh} ${start omission} ${start failure} ${switch}
    runHook postBuild
  '';
  installPhase = ''
    touch "$out"
  '';
}

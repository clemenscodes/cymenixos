{
  core,
  coreutils,
  gnugrep,
  lib,
  procps,
  util-linux,
  writeShellApplication,
}:
{
  name,
  expectation,
  text,
  runtime_inputs ? [ ],
  readiness ? false,
  repetition ? true,
}:
let
  inherit (lib) getExe replaceStrings;
  program = writeShellApplication {
    name = "${replaceStrings [ "_" ] [ "-" ] name}-probe";
    runtimeInputs = [
      coreutils
      gnugrep
      procps
      util-linux
    ]
    ++ runtime_inputs;
    inherit text;
  };
in
{
  inherit
    name
    expectation
    readiness
    repetition
    ;
  invocation = core.process.invocation (getExe program) [ ];
}

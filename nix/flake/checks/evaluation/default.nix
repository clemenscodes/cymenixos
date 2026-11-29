{
  cases,
  stdenvNoCC,
}: let
  deviations = builtins.filter (case: case.outcome != case.expectation) cases;
  report = builtins.concatStringsSep "" (map (deviation: "[EVALUATION] ${deviation.name}\n  outcome:     ${builtins.toJSON deviation.outcome}\n  expectation: ${builtins.toJSON deviation.expectation}\n") deviations);
in
  stdenvNoCC.mkDerivation {
    name = "evaluation";
    dontUnpack = true;
    inherit report;
    passAsFile = ["report"];
    buildPhase =
      if deviations == []
      then ''
        echo "[EVALUATION] ${toString (builtins.length cases)} cases agree with their expectation."
      ''
      else ''
        cat "$reportPath"
        echo "[EVALUATION] ${toString (builtins.length deviations)} of ${toString (builtins.length cases)} cases differ from their expectation."
        exit 1
      '';
    installPhase = ''
      touch "$out"
    '';
  }

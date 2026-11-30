{
  cases,
  stdenvNoCC,
}:
let
  inherit (builtins)
    concatStringsSep
    filter
    length
    toJSON
    ;
  deviation_presence = case: case.outcome != case.expectation;
  deviations = filter deviation_presence cases;
  deviation_text = deviation: ''
    [EVALUATION] ${deviation.name}
      outcome:     ${toJSON deviation.outcome}
      expectation: ${toJSON deviation.expectation}
  '';
  report = concatStringsSep "" (map deviation_text deviations);
  case_count = toString (length cases);
  deviation_count = toString (length deviations);
  deviation_share = "${deviation_count} of ${case_count} cases";
in
stdenvNoCC.mkDerivation {
  name = "evaluation";
  dontUnpack = true;
  inherit report;
  passAsFile = [ "report" ];
  buildPhase =
    if deviations == [ ] then
      ''
        echo "[EVALUATION] ${case_count} cases agree with their expectation."
      ''
    else
      ''
        cat "$reportPath"
        echo "[EVALUATION] ${deviation_share} differ from their expectation."
        exit 1
      '';
  installPhase = ''
    touch "$out"
  '';
}

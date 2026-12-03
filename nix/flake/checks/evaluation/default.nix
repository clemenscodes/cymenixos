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
    error: evaluation: ${deviation.name}
      outcome:     ${toJSON deviation.outcome}
      expectation: ${toJSON deviation.expectation}
  '';
  report = concatStringsSep "" (map deviation_text deviations);
  case_count = toString (length cases);
  deviation_count = toString (length deviations);
in
stdenvNoCC.mkDerivation {
  name = "evaluation";
  dontUnpack = true;
  inherit report;
  passAsFile = [ "report" ];
  buildPhase =
    if deviations == [ ] then
      ''
        echo "evaluation: ${case_count} cases passed"
      ''
    else
      ''
        cat "$reportPath"
        echo "error: evaluation: ${deviation_count} of ${case_count} cases failed"
        exit 1
      '';
  installPhase = ''
    touch "$out"
  '';
}

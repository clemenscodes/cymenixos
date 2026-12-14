{
  directory,
  cases,
  stdenvNoCC,
}:
let
  inherit (builtins)
    concatStringsSep
    filter
    length
    replaceStrings
    toJSON
    ;
  deviation_presence = case: case.outcome != case.expectation;
  deviations = filter deviation_presence cases;
  deviation_text = deviation: ''
    error: evaluation: ${directory}: ${deviation.name}
      outcome:     ${toJSON deviation.outcome}
      expectation: ${toJSON deviation.expectation}
  '';
  report = concatStringsSep "" (map deviation_text deviations);
  case_count = toString (length cases);
  deviation_count = toString (length deviations);
in
stdenvNoCC.mkDerivation {
  name = "evaluation-${replaceStrings [ "/" ] [ "-" ] directory}";
  dontUnpack = true;
  inherit report;
  passAsFile = [ "report" ];
  buildPhase =
    if deviations == [ ] then
      ''
        echo "evaluation: ${directory}: ${case_count} cases passed"
      ''
    else
      ''
        cat "$reportPath"
        echo "error: evaluation: ${directory}: ${deviation_count} of ${case_count} cases failed"
        exit 1
      '';
  installPhase = ''
    touch "$out"
  '';
}

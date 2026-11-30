{
  mozlz4a,
  stdenvNoCC,
  configuration,
}:
stdenvNoCC.mkDerivation {
  name = "search.json.mozlz4";
  nativeBuildInputs = [ mozlz4a ];
  inherit configuration;
  passAsFile = [ "configuration" ];
  buildCommand = ''
    mozlz4a "$configurationPath" "$out"
  '';
}

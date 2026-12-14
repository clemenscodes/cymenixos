{
  stdenvNoCC,
  yq-go,
  document_name,
  source,
}:
stdenvNoCC.mkDerivation {
  name = "${document_name}.json";
  nativeBuildInputs = [ yq-go ];
  buildCommand = ''
    yq --output-format json --indent 0 . ${source} > "$out"
  '';
}

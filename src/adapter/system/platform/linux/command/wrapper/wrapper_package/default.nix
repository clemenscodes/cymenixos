{
  stdenvNoCC,
  makeBinaryWrapper,
  program,
  search_path,
  variable_flags,
}:
stdenvNoCC.mkDerivation {
  name = "cymenixos";
  nativeBuildInputs = [ makeBinaryWrapper ];
  meta.mainProgram = "cymenixos";
  buildCommand = ''
    makeBinaryWrapper ${program}/bin/cymenixos "$out/bin/cymenixos" \
      --suffix PATH : ${search_path} ${variable_flags}
  '';
}

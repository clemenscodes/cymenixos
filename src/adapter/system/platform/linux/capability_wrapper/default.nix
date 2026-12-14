{
  stdenvNoCC,
  cymenixos,
}:
{
  name,
  program,
}:
stdenvNoCC.mkDerivation {
  name = "capability-wrapper-${name}";
  dontUnpack = true;
  dontFixup = true;
  buildPhase = ''
    cat "${cymenixos}/bin/cymenixos" > wrapper
    printf '\ncymenixos wrapper target %s\n' "${program}" >> wrapper
  '';
  installPhase = ''
    install --mode=0755 wrapper "$out"
  '';
}
